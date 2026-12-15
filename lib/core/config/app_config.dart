import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppEnvironment {
  production,
  localWeb,
  localAndroidEmulator,
}

class AppConfig {
  AppConfig._();

  static const String _envPrefsKey = 'threadly_env_mode';
  static const String _customUrlPrefsKey = 'threadly_custom_base_url';

  static const String productionUrl = 'https://usethreadly.com';
  static const String localWebUrl = 'http://localhost:5000';
  static const String localAndroidUrl = 'http://10.0.2.2:5000';

  // Free tier limit matching backend / web rules
  static const int freeTierProductLimit = 50;

  // Legal URLs
  static const String termsUrl = 'https://usethreadly.com/terms';
  static const String privacyUrl = 'https://usethreadly.com/privacy';
  static const String refundUrl = 'https://usethreadly.com/refund';

  static AppEnvironment _currentEnvironment = AppEnvironment.production;
  static String? _customUrl;

  static AppEnvironment get currentEnvironment => _currentEnvironment;
  static String? get customUrl => _customUrl;

  static String get baseUrl {
    if (_customUrl != null && _customUrl!.trim().isNotEmpty) {
      return _customUrl!.trim().replaceAll(RegExp(r'/+$'), '');
    }
    switch (_currentEnvironment) {
      case AppEnvironment.production:
        return productionUrl;
      case AppEnvironment.localWeb:
        return localWebUrl;
      case AppEnvironment.localAndroidEmulator:
        return localAndroidUrl;
    }
  }

  static String get environmentLabel {
    if (_customUrl != null && _customUrl!.trim().isNotEmpty) {
      return 'Custom ($_customUrl)';
    }
    switch (_currentEnvironment) {
      case AppEnvironment.production:
        return 'Production (usethreadly.com)';
      case AppEnvironment.localWeb:
        return 'Local Dev (localhost:5000)';
      case AppEnvironment.localAndroidEmulator:
        return 'Android Emulator (10.0.2.2:5000)';
    }
  }

  static bool get isProduction =>
      _currentEnvironment == AppEnvironment.production &&
      (_customUrl == null || _customUrl!.trim().isEmpty);

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedEnv = prefs.getString(_envPrefsKey);
    _customUrl = prefs.getString(_customUrlPrefsKey);
    if (savedEnv != null) {
      _currentEnvironment = AppEnvironment.values.firstWhere(
        (e) => e.name == savedEnv,
        orElse: () => AppEnvironment.production,
      );
    }
  }

  static Future<void> setEnvironment(AppEnvironment env) async {
    _currentEnvironment = env;
    _customUrl = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_envPrefsKey, env.name);
    await prefs.remove(_customUrlPrefsKey);
  }

  static Future<void> setCustomUrl(String? url) async {
    final clean = url?.trim();
    final prefs = await SharedPreferences.getInstance();
    if (clean == null || clean.isEmpty) {
      _customUrl = null;
      await prefs.remove(_customUrlPrefsKey);
    } else {
      _customUrl = clean;
      await prefs.setString(_customUrlPrefsKey, clean);
    }
  }

  static AppEnvironment get recommendedLocalEnvironment {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AppEnvironment.localAndroidEmulator;
    }
    return AppEnvironment.localWeb;
  }
}
