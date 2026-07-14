import 'package:flutter/foundation.dart';

/// Minimal debug-only logger. No data ever leaves the device.
class Logger {
  Logger._();

  static void log(String message, [Object? error]) {
    if (kDebugMode) {
      debugPrint('[PocketFlow] $message${error == null ? '' : ' | $error'}');
    }
  }
}
