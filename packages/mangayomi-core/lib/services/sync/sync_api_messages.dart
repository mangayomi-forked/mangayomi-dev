// What the user is told when the other end speaks another wire version
// line: which side is behind, and what to do about it.
import 'package:mangayomi_core/l10n/generated/app_localizations.dart';
import 'package:mangayomi_sync/mangayomi_sync.dart';

String syncApiMessage(
  AppLocalizations l10n,
  SyncApiCheck check,
  SyncTargetKind kind,
) {
  switch (check.verdict) {
    case SyncApiVerdict.appNeedsUpdate:
      return l10n.sync_api_app_needs_update;
    case SyncApiVerdict.targetNeedsUpdate:
      final version = check.requiredVersion ?? syncApiVersion;
      return switch (kind) {
        SyncTargetKind.server => l10n.sync_api_server_needs_update(version),
        SyncTargetKind.device => l10n.sync_api_device_needs_update(version),
        SyncTargetKind.unknown => l10n.sync_api_target_needs_update(version),
      };
    case SyncApiVerdict.compatible:
      return '';
  }
}
