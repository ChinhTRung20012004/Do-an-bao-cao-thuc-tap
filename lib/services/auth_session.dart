import 'package:flutter/foundation.dart';

class AuthSession {
  AuthSession._();

  static final ValueNotifier<bool> forceLogin = ValueNotifier<bool>(false);
  static final ValueNotifier<String?> pendingSnackBarMessage = ValueNotifier<String?>(null);

  static bool _isHandlingExpiration = false;

  static Future<void> expire({required Future<void> Function() clearToken}) async {
    if (_isHandlingExpiration) {
      return;
    }

    _isHandlingExpiration = true;
    try {
      await clearToken();
      pendingSnackBarMessage.value = 'Phiên đăng nhập đã hết hạn';
      forceLogin.value = true;
    } finally {
      _isHandlingExpiration = false;
    }
  }

  static void reset() {
    forceLogin.value = false;
    pendingSnackBarMessage.value = null;
    _isHandlingExpiration = false;
  }

  static String? consumePendingSnackBarMessage() {
    final message = pendingSnackBarMessage.value;
    pendingSnackBarMessage.value = null;
    return message;
  }
}