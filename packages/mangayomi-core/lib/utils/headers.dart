import 'dart:async';
import 'dart:convert';

import 'package:mangayomi_core/eval/http_response_extensions.dart';
import 'package:mangayomi_core/eval/lib.dart';
import 'package:mangayomi_core/modules/more/settings/general/providers/general_state_provider.dart';
import 'package:mangayomi_core/models/source.dart';
import 'package:mangayomi_core/utils/error_toast.dart';
import 'package:mangayomi_core/utils/utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'headers.g.dart';

/// Headers are static per source version, but computing them spins up a full
/// JS/Dart extension runtime. Cache them so widget builds never pay that cost.
final _sourceHeadersCache = <String, Map<String, String>>{};

@riverpod
Map<String, String> headers(
  Ref ref, {
  required String source,
  required String lang,
  required int? sourceId,
  String androidProxyServer = "",
}) {
  // Once the last listener drops, wait before actually disposing — this is
  // what covers rapid tab-switch unmount/remount without caching forever.
  // If a new listener shows up before the timer fires, onResume cancels it.
  final link = ref.keepAlive();
  Timer? timer;
  ref.onCancel(() {
    timer = Timer(const Duration(minutes: 5), link.close);
  });
  ref.onResume(() => timer?.cancel());
  ref.onDispose(() => timer?.cancel());
  final mSource = getSource(lang, source, sourceId, installedOnly: true);

  if (mSource == null) return {};

  final cacheKey =
      '${mSource.id}|${mSource.version}|${mSource.sourceCode?.hashCode}|$androidProxyServer';
  final base = _sourceHeadersCache.putIfAbsent(cacheKey, () {
    final headers = <String, String>{};
    // A source whose code will not run (empty, broken, half installed) has
    // no headers of its own, but its covers still load: before, the error
    // reached every cover of it, and the calendar failed to build.
    try {
      final fromSource = mSource.headers;
      if (fromSource != null && fromSource.isNotEmpty) {
        headers.addAll((jsonDecode(fromSource) as Map).toMapStringString!);
      }
      final service = getExtensionService(mSource, androidProxyServer);
      try {
        headers.addAll(service.getHeaders());
      } finally {
        service.dispose();
      }
    } catch (e, stack) {
      // A source whose code will not run has no headers of its own; keep the
      // covers loading and record what failed instead of throwing.
      recordError(
        e,
        stack: stack,
        source: 'headers',
        detail: '${mSource.name} (${mSource.lang})',
      );
    }
    return headers;
  });

  if (mSource.sourceCodeLanguage != SourceCodeLanguage.mihon) return base;

  final headers = Map<String, String>.of(base);
  headers['user-agent'] = ref.watch(userAgentStateProvider);
  return headers;
}
