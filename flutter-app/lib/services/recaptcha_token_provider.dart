import 'recaptcha_token_provider_stub.dart'
    if (dart.library.html) 'recaptcha_token_provider_web.dart';

abstract class RecaptchaTokenProvider {
  Future<String?> getToken({required String action});
}

RecaptchaTokenProvider createRecaptchaTokenProvider() =>
    createRecaptchaTokenProviderImpl();
