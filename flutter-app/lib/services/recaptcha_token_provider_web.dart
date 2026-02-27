import 'dart:js_interop';

import 'recaptcha_token_provider.dart';

@JS('powderMeterRecaptchaExecute')
external JSPromise<JSString?>? _powderMeterRecaptchaExecute(JSString action);

class _WebRecaptchaTokenProvider implements RecaptchaTokenProvider {
  @override
  Future<String?> getToken({required String action}) async {
    final tokenPromise = _powderMeterRecaptchaExecute(action.toJS);

    if (tokenPromise == null) {
      return null;
    }

    try {
      final token = await tokenPromise.toDart;
      final value = token?.toDart;
      if (value != null && value.isNotEmpty) {
        return value;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}

RecaptchaTokenProvider createRecaptchaTokenProviderImpl() =>
    _WebRecaptchaTokenProvider();
