import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

String resolveApiBaseUrl() {
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    return 'http://127.0.0.1:5000/api';
  }

  if (defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:5000/api';
  }

  return 'http://127.0.0.1:5000/api';
}