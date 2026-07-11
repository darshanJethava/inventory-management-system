import 'dart:io';
import 'package:flutter/foundation.dart';

enum Environment {
  development,
  production,
}

class ApiConfig {
  static const String _apiBaseUrlOverride = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static const String _appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static const String _apiPrefix = '/api/v1';

  // =========================
  // DEVELOPMENT URLS
  // =========================

  // Chrome/Web
  static const String _webDevBase = 'http://localhost:3000';

  // Android Emulator
  static const String _androidEmulatorBase = 'http://10.0.2.2:3000';

  // REAL Android Device (YOUR LAPTOP WIFI IP or localhost via adb reverse)
  static const String _physicalDeviceBase = 'http://localhost:3000';

  // Production
  static const String _productionBase =
      'https://inventory-management-system-teal-six.vercel.app';

  static Environment get environment {
    return _appEnv.toLowerCase() == 'production'
        ? Environment.production
        : Environment.development;
  }

  static String get baseApiUrl {
    // Manual override support
    final override = _normalizeBase(_apiBaseUrlOverride);

    if (override.isNotEmpty) {
      return _withPrefix(override);
    }

    // Production
    if (environment == Environment.production) {
      return _withPrefix(_productionBase);
    }

    // Flutter Web
    if (kIsWeb) {
      return _withPrefix(_webDevBase);
    }

    // Android
    if (Platform.isAndroid) {
      // Emulator
      if (_isAndroidEmulator()) {
        return _withPrefix(_androidEmulatorBase);
      }

      // Real device
      return _withPrefix(_physicalDeviceBase);
    }

    // Windows/macOS/Linux fallback
    return _withPrefix(_webDevBase);
  }

  static bool _isAndroidEmulator() {
    return !kIsWeb &&
        Platform.isAndroid &&
        (Platform.environment.containsKey('ANDROID_EMULATOR') ||
            Platform.environment.containsKey('ANDROID_SDK_ROOT'));
  }

  static String _withPrefix(String base) {
    final normalized = _normalizeBase(base);
    return '$normalized$_apiPrefix';
  }

  static String _normalizeBase(String base) {
    if (base.endsWith('/')) {
      return base.substring(0, base.length - 1);
    }
    return base;
  }
}