import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mangayomi_core/services/aniskip.dart';
import 'package:mangayomi_core/services/http/m_client.dart';

void main() {
  test('optional AniSkip requests do not show Cloudflare prompts', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(aniSkipProvider);
    final httpClient = container.read(aniSkipProvider.notifier).http;
    expect(httpClient, isNotNull);
    expect(AniSkip.showCloudFlareError, isFalse);

    final challenge = http.Response(
      '<title>Just a moment...</title>',
      403,
      request: http.Request(
        'GET',
        Uri.parse('https://api.aniskip.com/v2/skip-times/1/1'),
      ),
    );
    final logger = LoggerInterceptor(AniSkip.showCloudFlareError);
    expect(await logger.interceptResponse(response: challenge), same(challenge));
    final retry = ResolveCloudFlareChallenge(AniSkip.showCloudFlareError);
    expect(await retry.shouldAttemptRetryOnResponse(challenge), isFalse);
  });
}
