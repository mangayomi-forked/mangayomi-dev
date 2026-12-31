// Riverpod-facing orchestration for host sync's `/api/sync/v1` protocol.
// The wire transport lives in SyncTransport (services/sync/sync_transport.dart),
// applying a pulled response to local storage lives in SyncEntityApplier, and
// collecting local changes to upload lives in ChangedRows (services/sync/*) -
// this class only sequences those three pieces and turns their results into
// UI-facing state (toasts, progress, invalidated providers).
import 'package:mangayomi_core/eval/model/m_bridge.dart';
import 'package:mangayomi_core/l10n/generated/app_localizations.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/models/sync_preference.dart';
import 'package:mangayomi_core/modules/more/settings/appearance/providers/blend_level_state_provider.dart';
import 'package:mangayomi_core/modules/more/settings/appearance/providers/flex_scheme_color_state_provider.dart';
import 'package:mangayomi_core/modules/more/settings/appearance/providers/floating_navigation_bar_state_provider.dart';
import 'package:mangayomi_core/modules/more/settings/appearance/providers/pure_black_dark_mode_state_provider.dart';
import 'package:mangayomi_core/modules/more/settings/appearance/providers/theme_mode_state_provider.dart';
import 'package:mangayomi_core/modules/more/settings/browse/providers/browse_state_provider.dart';
import 'package:mangayomi_core/modules/more/settings/security/providers/security_state_provider.dart';
import 'package:mangayomi_core/modules/more/settings/sync/providers/sync_progress_provider.dart';
import 'package:mangayomi_core/modules/more/settings/sync/providers/sync_providers.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/providers/show_updates_badge_state_provider.dart';
import 'package:mangayomi_core/providers/tint_surfaces_state_provider.dart';
import 'package:mangayomi_core/services/background_work/background_work.dart';
import 'package:mangayomi_core/services/sync/sync_api_messages.dart';
import 'package:mangayomi_core/services/sync/sync_change_collector.dart';
import 'package:mangayomi_core/services/sync/sync_entity_applier.dart';
import 'package:mangayomi_core/services/sync/sync_transport.dart';
import 'package:mangayomi_core/services/sync_host/sync_host_providers.dart';
import 'package:mangayomi_core/services/sync_host/sync_secrets.dart';
import 'package:mangayomi_core/src/rust/api/sync_host.dart';
import 'package:mangayomi_core/utils/client_id.dart';
import 'package:mangayomi_core/utils/error_toast.dart';
import 'package:mangayomi_core/utils/log/logger.dart';
import 'package:mangayomi_sync/mangayomi_sync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
part 'sync_server.g.dart';

/// Matches the server's SYNC.maxRowsPerEntity. A changed-row batch larger
/// than this for one entity is split across more than one request rather
/// than sent in one oversized body.
const _maxRowsPerEntity = 5000;

@riverpod
class SyncServer extends _$SyncServer {
  final _entityApplier = const SyncEntityApplier();

  /// Where this sync's requests go; set when it starts.
  late SyncTransport _transport;

  @override
  void build({required int syncId}) {
    ref.keepAlive();
  }

  // ------------------------------------------------------------------
  // Public entry point
  // ------------------------------------------------------------------

  Future<bool> startSync(
    AppLocalizations? l10n,
    bool silent, {
    bool upload = false,
    bool download = false,
    bool bypassRestoreGuard = false,
  }) async {
    if (!ref.mounted) return false;
    // A restore in progress owns the sync server state until its own
    // post-restore upload runs (that call passes bypassRestoreGuard: true).
    // Anything else - the periodic timer or a manual trigger - must wait,
    // otherwise it could race the restore and pull stale data back down.
    if (!bypassRestoreGuard && ref.read(restoreSyncGuardProvider)) {
      if (!silent && l10n != null) {
        botToast(l10n.sync_restore_in_progress, second: 3);
      }
      return false;
    }
    if (!silent && l10n != null) {
      botToast(l10n.sync_starting, second: 500);
    }
    final progress = ref.read(syncProgressProvider(syncId: syncId).notifier);
    progress.begin();
    BackgroundWork.begin(BackgroundWorkKind.sync);
    try {
      final transport = await _openTransport();
      if (transport == null) {
        if (!silent && l10n != null) {
          botToast(l10n.sync_failed, second: 5);
        }
        return false;
      }
      _transport = transport;
      await _transport.checkVersion();
      if (!ref.mounted) return false;
      // Cheap safety net: covers a row created earlier in this same running
      // session, which the once-at-launch sweep in main.dart couldn't have
      // seen yet. See lib/utils/client_id.dart.
      await backfillMissingClientIds();
      if (!ref.mounted) return false;

      final notifier = ref.read(synchingProvider(syncId: syncId).notifier);
      _unsent = const [];
      final ok = upload
          ? await _forceUpload(notifier)
          : download
          ? await _fullDownload(notifier)
          : await _incrementalSync(notifier);

      if (!ok) {
        if (!silent && l10n != null) {
          botToast(l10n.sync_failed, second: 5);
        }
        return false;
      }
      if (ref.mounted) {
        ref.invalidate(synchingProvider(syncId: syncId));
      }
      if (_unsent.isNotEmpty) {
        // The rest synced; these never will until they change. Kept where
        // they can be found even after a sync no one watched.
        final unsent = _unsent.join(', ');
        final error = 'Rows too long to sync were left out: $unsent';
        if (silent || l10n == null) {
          recordError(error, source: 'sync', level: LogLevel.warning);
        } else {
          toastError(
            error,
            source: 'sync',
            message: l10n.sync_rows_not_sent(unsent),
          );
          return true;
        }
      }
      if (!silent && l10n != null) {
        botToast(l10n.sync_finished, second: 2);
      }
      return true;
    } on SyncApiIncompatible catch (error, stack) {
      if (silent || l10n == null) {
        recordError(error, stack: stack, source: 'sync');
      } else {
        toastError(
          error,
          stack: stack,
          source: 'sync',
          message: syncApiMessage(l10n, error.check, error.kind),
        );
      }
      return false;
    } catch (error, stack) {
      if (silent) {
        recordError(error, stack: stack, source: 'sync');
      } else {
        toastError(
          error,
          stack: stack,
          source: 'sync',
          message:
              error is _SyncRefusedOf &&
                  error.refused.invalidRequest &&
                  l10n != null
              ? l10n.sync_refused(error.what)
              : null,
        );
      }
      return false;
    } finally {
      progress.finish();
      BackgroundWork.end(BackgroundWorkKind.sync);
    }
  }

  // ------------------------------------------------------------------
  // Incremental sync: the normal path. One request handles every entity at
  // once; a request pages on its own (via cursors/sessionToken/hasMore)
  // until every entity has fully caught up, then saves the new `since`.
  // ------------------------------------------------------------------

  Future<bool> _incrementalSync(Synching notifier) {
    final prefs = ref.read(synchingProvider(syncId: syncId));
    return _syncLoop(
      notifier,
      since: prefs.since ?? 0,
      changed: ChangedRows.collect(prefs, notifier),
    );
  }

  /// Sends [changed] in chunks while paging through what the server has
  /// since [since], then saves the new `since`. With no [changed], it only
  /// pulls.
  Future<bool> _syncLoop(
    Synching notifier, {
    required int since,
    ChangedRows? changed,
  }) async {
    final chunks = changed?.chunked(_maxRowsPerEntity) ?? const [];
    final progress = ref.read(syncProgressProvider(syncId: syncId).notifier);
    progress.addTotal(chunks.length);

    Map<String, String?>? cursors;
    String? sessionToken;
    var chunkIndex = 0;

    while (true) {
      if (!ref.mounted) return false;
      final hasChunk = chunkIndex < chunks.length;
      final body = <String, dynamic>{
        'apiVersion': syncApiVersion,
        'since': since,
        'sessionToken': ?sessionToken,
        'cursors': ?cursors,
        if (hasChunk) ...chunks[chunkIndex],
      };
      if (hasChunk) chunkIndex += 1;

      final Map<String, dynamic> response;
      try {
        response = await _postSync(body);
      } on SyncRefused catch (refused, stack) {
        // Told with the row it names: only this request holds it.
        Error.throwWithStackTrace(_SyncRefusedOf(refused, body), stack);
      }
      if (hasChunk) progress.addDone(1);
      _trackDownloadProgress(progress, response);

      await _applyPulledEntities(response);
      sessionToken = response['sessionToken'] as String?;
      cursors = _decodeCursors(response['cursors']);
      final hasMore = response['hasMore'] == true;

      if (chunkIndex >= chunks.length && !hasMore) {
        final syncedAt = response['syncedAt'] as int?;
        if (syncedAt != null) {
          // One awaited write for both: see Synching.setSynced for why two
          // back-to-back setters here silently lost `since`.
          await notifier.setSynced(
            since: syncedAt,
            lastSync: DateTime.now().millisecondsSinceEpoch,
          );
          await changed?.clearUploaded(notifier);
        }
        _unsent = changed?.unsent ?? const [];
        return true;
      }
    }
  }

  // Adds this response's contribution to the progress bar using docs/sync_api.md's totalCounts and per-page row counts.
  void _trackDownloadProgress(
    SyncProgress progress,
    Map<String, dynamic> response,
  ) {
    final totalCounts = response['totalCounts'] as Map?;
    if (totalCounts != null) {
      final sum = totalCounts.values.fold<int>(0, (a, b) => a + (b as int));
      progress.addTotal(sum);
    }
    const pagedKeys = [
      'categories',
      'manga',
      'chapters',
      'tracks',
      'histories',
      'updates',
    ];
    final pageRows = pagedKeys.fold<int>(
      0,
      (a, key) => a + ((response[key] as List?)?.length ?? 0),
    );
    progress.addDone(pageRows);
  }

  // ------------------------------------------------------------------
  // "Upload only": local data should win. Every local row is sent, with its
  // wire `updatedAt` forced to now so it beats whatever the server holds,
  // batched like a normal upload. Deliberately does NOT delete anything on
  // the server that only exists there - diffing local against remote and
  // auto-deleting the difference would turn a client-side bug (or a fresh,
  // still-empty install) into a silent wipe of another device's data. This
  // narrows what the button promises versus the old server's full replace,
  // traded for not being a one-click way to destroy real data by accident.
  // ------------------------------------------------------------------

  Future<bool> _forceUpload(Synching notifier) {
    final prefs = ref.read(synchingProvider(syncId: syncId));
    final now = DateTime.now().millisecondsSinceEpoch;
    return _syncLoop(
      notifier,
      since: prefs.since ?? 0,
      changed: ChangedRows.collectAll(forcedUpdatedAt: now),
    );
  }

  // ------------------------------------------------------------------
  // "Download only": pull everything the server has, merged in via the
  // normal newest-wins upsert rule (purely additive, never deletes). Same
  // reasoning as _forceUpload for why this isn't a literal mirror: wiping
  // local rows the server doesn't happen to know about is a real way to
  // lose data over one dropped page or a server-side gap, for no upside
  // over just leaving them alone.
  // ------------------------------------------------------------------

  Future<bool> _fullDownload(Synching notifier) =>
      _syncLoop(notifier, since: 0);

  // ------------------------------------------------------------------
  // Wire transport
  // ------------------------------------------------------------------

  Future<Map<String, dynamic>> _postSync(Map<String, dynamic> body) =>
      _transport.postSync(body);

  /// What the last sync left out of its upload: see [ChangedRows.unsent].
  List<UnsentSyncRow> _unsent = const [];

  /// What this device syncs with: its own host, or a paired host. Null when
  /// no host is configured.
  Future<SyncTransport?> _openTransport() async {
    final prefs = ref.read(synchingProvider(syncId: syncId));
    if (prefs.server == SyncPreference.thisDeviceHost) {
      return LocalSyncTransport(await ref.read(syncHostEngineProvider.future));
    }
    final hostFingerprint = prefs.hostFingerprint;
    if (hostFingerprint != null && prefs.peerAddresses.isNotEmpty) {
      final identity = await SyncSecrets().identity();
      return PeerSyncTransport.trying(
        prefs.peerAddresses,
        (address) => SyncPeerClient(
          identity: identity,
          baseUrl: address,
          hostFingerprint: hostFingerprint,
          timeoutSeconds: 120,
        ),
        onReached: (address) {
          if (!ref.mounted) return;
          ref
              .read(synchingProvider(syncId: syncId).notifier)
              .rememberHostAddress(address);
        },
      );
    }
    return null;
  }

  Map<String, String?>? _decodeCursors(Object? raw) {
    if (raw is! Map) return null;
    return raw.map((key, value) => MapEntry(key as String, value as String?));
  }

  // ------------------------------------------------------------------
  // Applying a response's pulled entities to local storage, then
  // invalidating whatever app state depends on settings if they changed.
  // ------------------------------------------------------------------

  Future<void> _applyPulledEntities(Map<String, dynamic> response) async {
    final settingsChanged = await _entityApplier.apply(response);
    if (settingsChanged) _invalidateSettingsDerivedProviders();
  }

  void _invalidateSettingsDerivedProviders() {
    if (!ref.mounted) return;
    ref.invalidate(followSystemThemeStateProvider);
    ref.invalidate(themeModeStateProvider);
    ref.invalidate(blendLevelStateProvider);
    ref.invalidate(flexSchemeColorStateProvider);
    ref.invalidate(pureBlackDarkModeStateProvider);
    ref.invalidate(tintSurfacesStateProvider);
    ref.invalidate(floatingNavigationBarStateProvider);
    ref.invalidate(showUpdatesBadgeStateProvider);
    ref.invalidate(l10nLocaleStateProvider);
    ref.invalidate(extensionsRepoStateProvider(ItemType.manga));
    ref.invalidate(extensionsRepoStateProvider(ItemType.anime));
    ref.invalidate(extensionsRepoStateProvider(ItemType.novel));
  }
}

/// Triggers auto sync if sync is enabled, a host is connected,
/// autoSyncFrequency > 0, and enough time has elapsed since lastSync.
Future<void> autoSyncIfDue(dynamic ref, {int syncId = 1}) async {
  if (!ref.read(appUnlockedStateProvider)) return;

  final syncPrefs = ref.read(synchingProvider(syncId: syncId));
  if (!syncPrefs.syncOn) return;
  if (!syncPrefs.isConnected) return;

  final autoSyncFrequency = syncPrefs.autoSyncFrequency;
  if (autoSyncFrequency <= 0) return;

  final now = DateTime.now().millisecondsSinceEpoch;
  final lastSync = syncPrefs.lastSync ?? 0;
  final elapsedMs = now - lastSync;
  if (elapsedMs < autoSyncFrequency * 1000) return;

  if (ref.read(syncProgressProvider(syncId: syncId)).active) return;
  if (ref.read(restoreSyncGuardProvider)) return;

  await ref
      .read(syncServerProvider(syncId: syncId).notifier)
      .startSync(null, true);
}

/// A refusal told with the row of the request it names.
class _SyncRefusedOf implements Exception {
  _SyncRefusedOf(this.refused, Map<String, dynamic> body)
    : what = refused.describe(body);

  final SyncRefused refused;

  /// The row and field refused, such as `"Title" (link)`.
  final String what;

  @override
  String toString() => '$refused: $what';
}
