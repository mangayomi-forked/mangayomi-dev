import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_interceptor/http_interceptor.dart';
import 'package:mangayomi_core/eval/model/m_bridge.dart';

import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:mangayomi_core/eval/model/m_source.dart';
import 'package:mangayomi_core/utils/app_globals.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart'
    as flutter_inappwebview;
import 'package:mangayomi_core/models/settings.dart';
import 'package:http/io_client.dart';
import 'package:mangayomi_core/services/http/rhttp/src/model/settings.dart';
import 'package:mangayomi_core/utils/log/log.dart';
import 'package:mangayomi_core/services/http/rhttp/rhttp.dart' as rhttp;
import 'package:mangayomi_core/services/http/doh/doh_resolver.dart';
import 'package:mangayomi_core/services/http/doh/doh_providers.dart';
import 'package:mangayomi_core/services/http/doh/doh_custom_store.dart';
import 'package:mangayomi_core/services/http/cf_proxy_store.dart';
import 'package:mangayomi_core/services/remote_webview/remote_webview_host.dart';
import 'package:mangayomi_core/utils/localized_message.dart';
import 'package:mangayomi_core/utils/constant.dart';
import 'package:mangayomi_core/utils/error_toast.dart';

class MClient {
  MClient();
  static final defaultClient = IOClient(HttpClient());
  static final Map<rhttp.ClientSettings, Client> rhttpPool = {};
  static Client httpClient({
    Map<String, dynamic>? reqcopyWith,
    rhttp.ClientSettings? settings,
  }) {
    if (!(reqcopyWith?["useDartHttpClient"] ?? false)) {
      try {
        settings ??= rhttp.ClientSettings(
          throwOnStatusCode: false,
          proxySettings: reqcopyWith?["noProxy"] ?? false
              ? const rhttp.ProxySettings.noProxy()
              : null,
          timeout: reqcopyWith?["timeout"] != null
              ? Duration(seconds: reqcopyWith?["timeout"])
              : null,
          timeoutSettings: TimeoutSettings(
            connectTimeout: reqcopyWith?["connectTimeout"] != null
                ? Duration(seconds: reqcopyWith?["connectTimeout"])
                : null,
          ),
          tlsSettings: rhttp.TlsSettings(
            verifyCertificates: reqcopyWith?["verifyCertificates"] ?? false,
          ),
        );
        return rhttpPool.putIfAbsent(settings, () {
          return rhttp.RhttpCompatibleClient.createSync(settings: settings);
        });
      } catch (_) {}
    }
    return defaultClient;
  }

  static InterceptedClient init({
    MSource? source,
    Map<String, dynamic>? reqcopyWith,
    rhttp.ClientSettings? settings,
    bool showCloudFlareError = true,
    bool useDefaultUserAgent = false,
  }) {
    final appSettings = settingsRepository.currentOrNull;
    final useDoH = appSettings?.doHEnabled ?? false;
    final doHProviderId = appSettings?.doHProviderId;

    DnsSettings? dnsSettings;

    if (useDoH && doHProviderId != null) {
      // Use DoH resolver with the selected provider — either a preset or, when
      // the custom sentinel id is set, one built from the user's saved URL.
      final provider = doHProviderId == DoHProviders.customId
          ? (DohCustomStore.url.trim().isNotEmpty
                ? DoHProviders.custom(DohCustomStore.url.trim())
                : null)
          : DoHProviders.byId[doHProviderId];
      if (provider != null) {
        dnsSettings = DnsSettings.dynamic(
          resolver: (host) => DoHResolver.resolve(host, provider: provider),
        );
      }
    } else if (customDns != null && customDns!.trim().isNotEmpty) {
      // Fallback to custom static DNS
      dnsSettings = DnsSettings.dynamic(resolver: (host) async => [customDns!]);
    }

    // Apply DNS settings if configured
    final clientSettings = dnsSettings != null
        ? settings?.copyWith(dnsSettings: dnsSettings) ??
              ClientSettings(dnsSettings: dnsSettings)
        : settings;

    final sourceName = source?.name;
    return InterceptedClient.build(
      client: httpClient(settings: clientSettings, reqcopyWith: reqcopyWith),
      retryPolicy: ResolveCloudFlareChallenge(showCloudFlareError),
      interceptors: [
        MCookieManager(reqcopyWith, useDefaultUserAgent: useDefaultUserAgent),
        LoggerInterceptor(showCloudFlareError, sourceName: sourceName),
      ],
    );
  }

  // Matches request/stored hosts either way (exact, or one a subdomain of
  // the other) on a real dot boundary - a plain host.contains(stored) check
  // only matched when the stored host happened to be the shorter one, so a
  // cookie captured under a more specific host (e.g. the WebView landing on
  // "www.example.com") never got attached to requests against the bare
  // domain "example.com" a source actually scrapes, leaving Cloudflare
  // looking "unresolved" even right after a successful manual bypass.
  static bool _hostsMatch(String a, String b) {
    return a == b || a.endsWith('.$b') || b.endsWith('.$a') || a.contains(b);
  }

  static Map<String, String> getCookiesPref(
    String url, {
    List<MCookie>? cookiesList,
  }) {
    cookiesList ??= settingsRepository.currentOrNull?.cookiesList ?? [];
    if (cookiesList.isEmpty) return {};
    final host = Uri.parse(url).host;
    final matching = cookiesList.where(
      (element) =>
          element.host != null &&
          element.cookie != null &&
          element.cookie!.isNotEmpty &&
          _hostsMatch(host, element.host!),
    );
    if (matching.isEmpty) return {};
    final cookieMap = <String, String>{};
    for (final entry in matching) {
      for (final pair in entry.cookie!.split(';')) {
        final trimmed = pair.trim();
        if (trimmed.isEmpty) continue;
        final parts = trimmed.split('=');
        if (parts.length >= 2) {
          final key = parts[0].trim();
          final val = parts.sublist(1).join('=').trim();
          cookieMap[key] = val;
        }
      }
    }
    if (cookieMap.isEmpty) return {};
    final combined = cookieMap.entries
        .map((e) => '${e.key}=${e.value}')
        .join('; ');
    return {HttpHeaders.cookieHeader: combined};
  }

  static Future<void> setCookie(
    String url,
    String ua,
    flutter_inappwebview.InAppWebViewController? webViewController, {
    String? cookie,
  }) async {
    List<String> cookies = [];
    // if incoming cookie is not empty, use it first
    if (cookie != null && cookie.isNotEmpty) {
      cookies = cookie
          .split(RegExp('(?<=)(,)(?=[^;]+?=)'))
          .where((cookie) => cookie.isNotEmpty)
          .toList();
    } else if (!Platform.isLinux) {
      cookies =
          (await flutter_inappwebview.CookieManager.instance(
                webViewEnvironment: webViewEnvironment,
              ).getCookies(
                url: flutter_inappwebview.WebUri(url),
                webViewController: webViewController,
              ))
              .map((e) => "${e.name}=${e.value}")
              .toList();
    }
    if (cookies.isNotEmpty) {
      final host = Uri.parse(url).host;
      final newCookie = cookies.join("; ");
      final existingCookies = settingsRepository.current.cookiesList ?? [];
      final filteredCookies = removeCookiesForHost(existingCookies, host);
      filteredCookies.add(
        MCookie()
          ..host = host
          ..cookie = newCookie,
      );
      await settingsRepository.update((s) => s.cookiesList = filteredCookies);
    }
    ua = normalizeUserAgent(ua);
    if (ua.isNotEmpty) {
      await settingsRepository.update((s) => s.userAgent = ua);
    }
  }

  static List<MCookie> removeCookiesForHost(
    List<MCookie> allCookies,
    String host,
  ) {
    return allCookies
        .where((cookie) => !_hostsMatch(host, cookie.host!))
        .toList();
  }

  static Future<void> deleteAllCookies(String url) async {
    final oldCookies = settingsRepository.current.cookiesList ?? [];
    final host = Uri.parse(url).host;
    final newCookies = removeCookiesForHost(oldCookies, host);
    await settingsRepository.update((s) => s.cookiesList = newCookies);
  }
}

class MCookieManager implements HttpInterceptor {
  MCookieManager(this.reqcopyWith, {this.useDefaultUserAgent = false});

  Map<String, dynamic>? reqcopyWith;
  final bool useDefaultUserAgent;

  @override
  bool shouldInterceptRequest({required BaseRequest request}) => true;

  @override
  bool shouldInterceptResponse({required BaseResponse response}) => true;

  @override
  Future<BaseRequest> interceptRequest({required BaseRequest request}) async {
    final settings = settingsRepository.currentOrNull;
    final cookie = MClient.getCookiesPref(
      request.url.toString(),
      cookiesList: settings?.cookiesList ?? const <MCookie>[],
    );
    applyStoredRequestHeaders(
      request,
      cookieHeaders: cookie,
      userAgent: settings?.userAgent ?? defaultUserAgent,
      useDefaultUserAgent: useDefaultUserAgent,
    );
    try {
      if (reqcopyWith != null) {
        if (reqcopyWith!["followRedirects"] != null) {
          request.followRedirects = reqcopyWith!["followRedirects"];
        }
        if (reqcopyWith!["maxRedirects"] != null) {
          request.maxRedirects = reqcopyWith!["maxRedirects"];
        }
        if (reqcopyWith!["contentLength"] != null) {
          request.contentLength = reqcopyWith!["contentLength"];
        }
        if (reqcopyWith!["persistentConnection"] != null) {
          request.persistentConnection = reqcopyWith!["persistentConnection"];
        }
      }
    } catch (_) {}
    return request;
  }

  @override
  Future<BaseResponse> interceptResponse({
    required BaseResponse response,
  }) async {
    return response;
  }
}

/// Linux WebViews can persist `navigator.userAgent` as a JSON string, including
/// the outer quotes. Normalize both newly captured and already saved values so
/// they cannot keep producing rejected requests after an app update.
@visibleForTesting
String normalizeUserAgent(String userAgent) {
  final value = userAgent.trim();
  if (value.length >= 2 && value.startsWith('"') && value.endsWith('"')) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is String) return decoded.trim();
    } catch (_) {}
  }
  return value;
}

/// Applies the configured browser identity as a fallback. Extensions that need
/// a source-specific user agent keep their explicit header.
@visibleForTesting
void applyDefaultUserAgent(BaseRequest request, String? userAgent) {
  if (hasUserAgentHeader(request.headers) || userAgent == null) return;

  final normalized = normalizeUserAgent(userAgent);
  if (normalized.isNotEmpty) {
    request.headers[HttpHeaders.userAgentHeader] = normalized;
  }
}

@visibleForTesting
bool hasUserAgentHeader(Map<String, String> headers) =>
    headers.keys.any((key) => key.toLowerCase() == HttpHeaders.userAgentHeader);

@visibleForTesting
void applyStoredRequestHeaders(
  BaseRequest request, {
  required Map<String, String> cookieHeaders,
  required String? userAgent,
  required bool useDefaultUserAgent,
}) {
  if (cookieHeaders.isNotEmpty) {
    final stored = cookieHeaders[HttpHeaders.cookieHeader];
    final existing = request.headers[HttpHeaders.cookieHeader];
    if (existing == null) {
      request.headers.addAll(cookieHeaders);
    } else if (stored != null) {
      // A source that sends its own cookie header must still receive the
      // clearance cookie a browser solve saved, or every request to that host
      // pays for another solve that the site has already answered.
      final sent = existing
          .split(';')
          .map((pair) => pair.split('=').first.trim())
          .toSet();
      final extra = stored
          .split(';')
          .map((pair) => pair.trim())
          .where(
            (pair) =>
                pair.isNotEmpty && !sent.contains(pair.split('=').first.trim()),
          );
      if (extra.isNotEmpty) {
        request.headers[HttpHeaders.cookieHeader] =
            '$existing; ${extra.join('; ')}';
      }
    }
  }
  if (cookieHeaders.isNotEmpty || useDefaultUserAgent) {
    applyDefaultUserAgent(request, userAgent);
  }
}

const _redactedHeaders = {
  'authorization',
  'proxy-authorization',
  'cookie',
  'set-cookie',
  'x-api-key',
  'simkl-api-key',
  'trakt-api-key',
};

/// Logs end up in a file users share on bug reports, so tracker bearer
/// tokens and site session cookies must never be written there.
@visibleForTesting
Map<String, String> redactHeaders(Map<String, String> headers) => {
  for (final MapEntry(:key, :value) in headers.entries)
    key: _redactedHeaders.contains(key.toLowerCase()) ? '<redacted>' : value,
};

final _redactedHeaderInText = RegExp(
  '\\b(${_redactedHeaders.map(RegExp.escape).join('|')}): [^,}]*',
  caseSensitive: false,
);

/// [redactHeaders] for a line that already holds a printed header map, such
/// as the worker isolate's request logs, which reach the main isolate as text.
String redactHeadersInText(String text) =>
    text.replaceAllMapped(_redactedHeaderInText, (m) => '${m[1]}: <redacted>');

class LoggerInterceptor implements HttpInterceptor {
  LoggerInterceptor(this.showCloudFlareError, {this.sourceName});
  bool showCloudFlareError;
  final String? sourceName;
  @override
  bool shouldInterceptRequest({required BaseRequest request}) => true;

  @override
  bool shouldInterceptResponse({required BaseResponse response}) => true;

  @override
  Future<BaseRequest> interceptRequest({required BaseRequest request}) async {
    final head = "----- Request -----\n${request.toString()}\nheaders: ";

    if (kDebugMode || useLogger) {
      // The console keeps the real headers for debugging; only the log file,
      // which gets shared, has them redacted.
      // ignore: avoid_print
      print("$head${request.headers}");
      Logger.add(LoggerLevel.info, "$head${redactHeaders(request.headers)}");
    }

    return request;
  }

  @override
  Future<BaseResponse> interceptResponse({
    required BaseResponse response,
  }) async {
    if (showCloudFlareError) {
      final cloudflare = isCloudflare(response);
      final content =
          "----- Response -----\n${response.request?.method}: ${response.request?.url}, statusCode: ${response.statusCode} ${cloudflare ? "Failed to bypass Cloudflare" : ""}";

      if (kDebugMode || useLogger) {
        // ignore: avoid_print
        print(content);
        Logger.add(LoggerLevel.info, content);
      }
      if (cloudflare) {
        final scope = Zone.current[_cloudflareAlertScopeKey];
        if (scope is CloudflareAlertScope) {
          scope._record(response);
        } else {
          _showCloudflareAlert(response, sourceName: sourceName);
          // Nothing above this request can tell whether the challenge broke a
          // usable result, and handing the challenge page back lets a source
          // parse it into an empty list that the reader shows as "no results"
          // with no cause. Fail the request with the reason instead.
          throw _cloudflareErrorMessage(response, sourceName: sourceName);
        }
      }
    }

    return response;
  }
}

final _cloudflareAlertScopeKey = Object();

/// Defers a final Cloudflare alert until a higher-level operation knows
/// whether that challenged request actually prevented a usable result.
class CloudflareAlertScope {
  CloudflareAlertScope({void Function(BaseResponse)? onShow})
    : _onShow = onShow ?? _showCloudflareAlert;

  final void Function(BaseResponse) _onShow;
  BaseResponse? _pendingResponse;

  Future<T> run<T>(
    Future<T> Function() operation, {
    required bool Function(T result) hasUsableResult,
  }) async {
    _pendingResponse = null;
    try {
      final result = await runZoned(
        operation,
        zoneValues: {_cloudflareAlertScopeKey: this},
      );
      _complete(hasUsableResult: hasUsableResult(result));
      return result;
    } catch (_) {
      _complete(hasUsableResult: false);
      rethrow;
    }
  }

  void _record(BaseResponse response) {
    _pendingResponse = response;
  }

  void _complete({required bool hasUsableResult}) {
    if (hasUsableResult) {
      _pendingResponse = null;
      return;
    }
    final response = _pendingResponse;
    _pendingResponse = null;
    if (response != null) _onShow(response);
  }
}

void _showCloudflareAlert(BaseResponse response, {String? sourceName}) {
  // The in-app resolver is disabled on Linux, and cookies cannot be read back
  // from a webview there either, so the offer to solve it manually in one is
  // an offer nobody on Linux can take. A proxy is the only thing that gets
  // past this, so say that instead.
  final noResolverAvailable =
      Platform.isLinux && CfProxyStore.url.trim().isEmpty;
  final subject = _cloudflareSubject(response, sourceName);
  try {
    botToast(
      noResolverAvailable
          ? "$subject needs a Cloudflare browser check. Add bypass URL: Settings > General."
          : "$subject: Cloudflare verification required (HTTP ${response.statusCode})",
      // The button opens the webview resolver, which does nothing on Linux.
      hasCloudFlare: !noResolverAvailable,
      url: response.request?.url.toString(),
      maxLines: noResolverAvailable ? 6 : 2,
    );
  } catch (_) {
    throw _cloudflareErrorMessage(response, sourceName: sourceName);
  }
}

/// The source's name when the caller knows it, else the challenged host, so
/// the message never describes a challenge without saying which site raised it.
String _cloudflareSubject(BaseResponse response, String? sourceName) {
  final name = sourceName?.trim() ?? '';
  if (name.isNotEmpty) return name;
  final host = response.request?.url.host ?? '';
  return host.isNotEmpty ? host : 'This source';
}

/// Explains a challenge that no clearance path could solve. A reader that
/// shows this instead of an empty page says why the source returned nothing.
String _cloudflareErrorMessage(BaseResponse response, {String? sourceName}) {
  final subject = _cloudflareSubject(response, sourceName);
  if (Platform.isLinux && CfProxyStore.url.trim().isEmpty) {
    return "$subject needs a Cloudflare browser check, and this desktop app "
        "cannot complete one. Set a FlareSolverr or Byparr URL in "
        "Settings > General, then reload.";
  }
  return "$subject did not pass the Cloudflare browser check "
      "(HTTP ${response.statusCode}). Use \"Resolve challenge\" in the "
      "notification, or set a bypass URL in Settings > General.";
}

/// The markers Cloudflare's managed-challenge page always carries. A challenge
/// replayed from a cache can arrive without the `cf-mitigated` header, so the
/// page itself is the remaining signal.
final _cloudflareInterstitial = RegExp(
  r'_cf_chl_opt|challenge-platform/scripts|cf-browser-verification|just a moment',
  caseSensitive: false,
);

bool isCloudflare(BaseResponse response) {
  // Only a 403/503 challenge counts. `server: cloudflare` only means Cloudflare
  // proxied the response, and a site can answer its own 403 or 503, neither of
  // which a browser could solve.
  if (response.statusCode != 403 && response.statusCode != 503) return false;
  for (final entry in response.headers.entries) {
    if (entry.key.trim().toLowerCase() == 'cf-mitigated') {
      // Cloudflare documents `cf-mitigated: challenge` as the authoritative
      // Challenge Page signal. Repeated headers arrive folded into one
      // comma-separated value.
      final values = entry.value.toLowerCase().split(',').map((v) => v.trim());
      return values.contains('challenge');
    }
  }
  final body = response is http.Response ? response.body : '';
  return _cloudflareInterstitial.hasMatch(body);
}

class ResolveCloudFlareChallenge implements RetryPolicy {
  bool showCloudFlareError;
  ResolveCloudFlareChallenge(this.showCloudFlareError);

  /// One clearance attempt and one retry. A second challenge after a cleared
  /// retry means the clearance did not take, and a second full browser load
  /// only delays the message the reader needs.
  @override
  int get maxRetryAttempts => 1;

  /// Transport failures are reported to the caller as before; only a
  /// Cloudflare challenge response triggers a retry.
  @override
  Future<bool> shouldAttemptRetryOnException(
    Exception reason,
    BaseRequest request,
  ) async => false;

  @override
  Duration delayRetryAttemptOnException({required int retryAttempt}) =>
      Duration.zero;

  @override
  Duration delayRetryAttemptOnResponse({required int retryAttempt}) =>
      Duration.zero;
  @override
  Future<bool> shouldAttemptRetryOnResponse(BaseResponse response) async {
    if (!showCloudFlareError) return false;
    if (!isCloudflare(response)) return false;
    final url = response.request!.url.toString();

    // Prefer an external Cloudflare-bypass proxy (FlareSolverr / Byparr) when
    // one is configured. It also works on Linux, where the in-app webview
    // resolver below is disabled.
    final proxyUrl = CfProxyStore.url.trim();
    if (proxyUrl.isNotEmpty) {
      return solveWithCfProxy(proxyUrl, url);
    }

    // Fall back to the bundled webview resolver (not available on Linux).
    if (Platform.isLinux) return false;
    try {
      return await http
          .post(
            Uri.parse('http://localhost:$cfPort/resolve_cf'),
            headers: {HttpHeaders.contentTypeHeader: 'application/json'},
            body: jsonEncode({'url': url}),
          )
          .then((res) {
            if (res.statusCode == 200) {
              final data = jsonDecode(res.body) as Map<String, dynamic>;
              return data['result'] as bool;
            }
            return false;
          });
    } catch (e, stackTrace) {
      recordError(e, stack: stackTrace, source: 'm_client');
      return false;
    }
  }
}

/// Solves a Cloudflare challenge for [targetUrl] through a FlareSolverr- /
/// Byparr-compatible proxy at [proxyUrl] (e.g. `http://localhost:8191/v1`).
///
/// On success it stores the returned `cf_clearance` cookies + user-agent via
/// [MClient.setCookie] (exactly like the webview resolver does), so the retried
/// request carries them, and returns `true` to trigger the retry.
Future<bool> solveWithCfProxy(String proxyUrl, String targetUrl) async {
  try {
    final res = await http
        .post(
          Uri.parse(proxyUrl),
          headers: {HttpHeaders.contentTypeHeader: 'application/json'},
          body: jsonEncode({
            'cmd': 'request.get',
            'url': targetUrl,
            'maxTimeout': 60000,
          }),
        )
        .timeout(const Duration(seconds: 70));
    if (res.statusCode != 200) return false;

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (data['status'] != 'ok') return false;

    final solution = data['solution'] as Map<String, dynamic>?;
    if (solution == null) return false;

    final cookieList = (solution['cookies'] as List?) ?? [];
    final cookie = cookieList
        .whereType<Map>()
        .map((c) => "${c['name']}=${c['value']}")
        .join('; ');
    if (cookie.isEmpty) return false;

    final ua = (solution['userAgent'] as String?) ?? '';
    await MClient.setCookie(targetUrl, ua, null, cookie: cookie);
    return true;
  } catch (e) {
    if (kDebugMode) {
      debugPrint('CF proxy solve failed: $e');
    }
    return false;
  }
}

int cfPort = 0;

/// Secret the extension server presents to drive WebViews over
/// [RemoteWebViewHost.path]; regenerated every time the server starts.
String webviewBridgeToken = '';
HttpServer? _cfServer;

String _newWebviewBridgeToken() {
  final random = Random.secure();
  return List.generate(
    32,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

/// Cloudflare Resolution Webview Server
Future<void> webviewServer() async {
  try {
    _cfServer = await HttpServer.bind(InternetAddress.loopbackIPv4, cfPort);
    cfPort = _cfServer!.port;
    webviewBridgeToken = _newWebviewBridgeToken();
    _cfServer!.listen(
      (HttpRequest request) {
        if (request.uri.path == RemoteWebViewHost.path) {
          unawaited(
            RemoteWebViewHost.accept(request, token: webviewBridgeToken),
          );
        } else if (request.method == 'POST' &&
            request.uri.path == '/resolve_cf') {
          _handleResolveCf(request);
        } else if (request.method == 'POST' &&
            request.uri.path == '/evaluateJavascriptViaWebview') {
          _evaluateJavascriptViaWebview(request);
        } else {
          request.response
            ..statusCode = HttpStatus.notFound
            ..write('Not Found')
            ..close();
        }
      },
      onError: (e, st) {
        if (kDebugMode) {
          debugPrint("CF server listener error: $e\n$st");
        }
      },
      cancelOnError: false,
    );
  } catch (e, st) {
    if (kDebugMode) {
      debugPrint(
        "Couldn't start Cloudflare Resolution Webview Server: $e\n$st",
      );
    }
    botToast(
      localizedMessage(
        (l10n) => l10n.cloudflare_resolution_webview_server_start_failed,
      ),
    );
  }
}

Future<void> stopwebviewServer() async {
  final server = _cfServer;
  if (server == null) return;
  try {
    await server.close(force: true);
  } finally {
    _cfServer = null;
    cfPort = 0;
    webviewBridgeToken = '';
  }
}

void _handleResolveCf(HttpRequest request) async {
  int time = 0;
  bool timeOut = false;
  bool solved = false;
  try {
    final body = await utf8.decoder.bind(request).join();
    final data = jsonDecode(body) as Map<String, dynamic>;
    final url = data['url'] as String?;

    if (url == null) {
      request.response
        ..statusCode = HttpStatus.badRequest
        ..write(jsonEncode({'error': 'Missing url parameter'}))
        ..close();
      return;
    }

    final webUri = flutter_inappwebview.WebUri(url);

    // Whether the challenge actually passed is determined by Cloudflare's
    // own cf_clearance cookie, which it only sets once the challenge is
    // solved. The previous check (a string search for '#challenge-success-
    // text' in document.head.innerHTML) is unreliable: Cloudflare's
    // challenge template references that id in a <style> block in <head>
    // from the very first load, pass or fail, so the search was true
    // immediately and the resolver silently ran out the clock without ever
    // saving cookies.
    Future<bool> hasClearanceCookie(
      flutter_inappwebview.InAppWebViewController? controller,
    ) async {
      try {
        final cookies = await flutter_inappwebview.CookieManager.instance(
          webViewEnvironment: webViewEnvironment,
        ).getCookies(url: webUri, webViewController: controller);
        return cookies.any((c) => c.name == 'cf_clearance');
      } catch (_) {
        return false;
      }
    }

    flutter_inappwebview.HeadlessInAppWebView? headlessWebView;
    headlessWebView = flutter_inappwebview.HeadlessInAppWebView(
      webViewEnvironment: webViewEnvironment,
      initialUrlRequest: flutter_inappwebview.URLRequest(url: webUri),
      onLoadStop: (controller, url) async {
        solved = await hasClearanceCookie(controller);

        await Future.doWhile(() async {
          if (!timeOut && !solved) {
            solved = await hasClearanceCookie(controller);
          }
          if (!solved) {
            await Future.delayed(const Duration(milliseconds: 300));
          }
          return !solved && !timeOut;
        });

        if (solved) {
          final ua =
              await controller.evaluateJavascript(
                source: "navigator.userAgent",
              ) ??
              "";
          await MClient.setCookie(url.toString(), ua, controller);
        }
      },
    );

    headlessWebView.run();

    await Future.doWhile(() async {
      timeOut = time == 15;
      if (solved || timeOut) {
        return false;
      }
      await Future.delayed(const Duration(seconds: 1));
      time++;
      return true;
    });
    try {
      headlessWebView.dispose();
    } catch (_) {}

    request.response
      ..headers.contentType = ContentType.json
      ..write(jsonEncode({'result': solved}))
      ..close();
  } catch (e) {
    request.response
      ..statusCode = HttpStatus.badRequest
      ..write(jsonEncode({'error': 'Invalid JSON'}))
      ..close();
  }
}

Future<void> _evaluateJavascriptViaWebview(HttpRequest request) async {
  try {
    final body = await utf8.decoder.bind(request).join();
    final data = jsonDecode(body) as Map<String, dynamic>;
    final url = data['url'] as String;
    final headers =
        (data['headers'] as Map<String, dynamic>?)?.map(
          (key, value) => MapEntry(key, value.toString()),
        ) ??
        {};
    final scripts =
        (data['scripts'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    final time = data['time'] as int? ?? 30;

    int t = 0;
    bool timeOut = false;
    bool isOk = false;
    String response = "";
    flutter_inappwebview.HeadlessInAppWebView? headlessWebView;
    try {
      headlessWebView = flutter_inappwebview.HeadlessInAppWebView(
        webViewEnvironment: webViewEnvironment,
        onWebViewCreated: (controller) {
          controller.addJavaScriptHandler(
            handlerName: 'setResponse',
            callback: (args) {
              response = args[0] as String;
              isOk = true;
            },
          );
        },
        initialUrlRequest: flutter_inappwebview.URLRequest(
          url: flutter_inappwebview.WebUri(url),
          headers: headers,
        ),
        onLoadStop: (controller, url) async {
          for (var script in scripts) {
            await controller.platform.evaluateJavascript(source: script);
          }
        },
      );

      await headlessWebView.run();

      await Future.doWhile(() async {
        timeOut = time == t;
        if (timeOut || isOk) {
          return false;
        }
        await Future.delayed(const Duration(seconds: 1));
        t++;
        return true;
      });
    } finally {
      try {
        await headlessWebView?.dispose();
      } catch (_) {}
    }
    request.response
      ..headers.contentType = ContentType.json
      ..write(jsonEncode({'result': response}))
      ..close();
  } catch (_) {
    request.response
      ..statusCode = HttpStatus.badRequest
      ..write(jsonEncode({'error': 'Invalid JSON'}))
      ..close();
  }
}
