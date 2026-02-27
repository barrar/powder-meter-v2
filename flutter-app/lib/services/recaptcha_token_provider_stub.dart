import 'recaptcha_token_provider.dart';

class _StubRecaptchaTokenProvider implements RecaptchaTokenProvider {
  @override
  Future<String?> getToken({required String action}) async {
    return null;
  }
}

RecaptchaTokenProvider createRecaptchaTokenProviderImpl() =>
    _StubRecaptchaTokenProvider();
