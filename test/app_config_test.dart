import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/config/app_config.dart';

void main() {
  test('baseUrl usa un respaldo automatico sin dart-define', () {
    final isAndroid =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    expect(
      AppConfig.baseUrl,
      isAndroid ? AppConfig.androidFallbackUrl : AppConfig.webFallbackUrl,
    );
    expect(AppConfig.apiBaseUrl, endsWith('/api'));
    expect(AppConfig.socketUrl, AppConfig.baseUrl);
  });
}
