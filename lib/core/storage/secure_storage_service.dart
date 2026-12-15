import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  SecureStorageService._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  static const _tokenKey = 'threadly_jwt_token';
  static const _userKey = 'threadly_user_json';
  static const _pinKey = 'threadly_quick_lock_pin';
  static const _biometricEnabledKey = 'threadly_biometric_enabled';

  static Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  static Future<String?> getToken() async {
    return _storage.read(key: _tokenKey);
  }

  static Future<void> saveUserMap(Map<String, dynamic> user) async {
    await _storage.write(key: _userKey, value: jsonEncode(user));
    if (user['token'] is String && (user['token'] as String).isNotEmpty) {
      await saveToken(user['token'] as String);
    }
  }

  static Future<Map<String, dynamic>?> getUserMap() async {
    final raw = await _storage.read(key: _userKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearAuth() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
  }

  static Future<void> saveQuickLockPin(String? pin) async {
    if (pin == null || pin.isEmpty) {
      await _storage.delete(key: _pinKey);
    } else {
      await _storage.write(key: _pinKey, value: pin);
    }
  }

  static Future<String?> getQuickLockPin() async {
    return _storage.read(key: _pinKey);
  }

  static Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.write(key: _biometricEnabledKey, value: enabled ? 'true' : 'false');
  }

  static Future<bool> isBiometricEnabled() async {
    final val = await _storage.read(key: _biometricEnabledKey);
    return val == 'true';
  }
}
