import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import '../../../main.dart' show rootNavigatorKey, rootScaffoldMessengerKey;
import '../../../core/network/api_client.dart';
import '../../../core/storage/offline_cache_service.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../models/auth_models.dart';

class AuthState {
  const AuthState({
    this.isInitialized = false,
    this.isLoading = false,
    this.user,
    this.business,
    this.isLocked = false,
    this.hasPinConfigured = false,
    this.biometricEnabled = false,
    this.biometricSupported = false,
    this.needsBusinessSetup = false,
    this.error,
  });

  final bool isInitialized;
  final bool isLoading;
  final UserModel? user;
  final BusinessProfile? business;
  final bool isLocked;
  final bool hasPinConfigured;
  final bool biometricEnabled;
  final bool biometricSupported;
  final bool needsBusinessSetup;
  final String? error;

  bool get isAuthenticated => user != null && user!.token.isNotEmpty;

  AuthState copyWith({
    bool? isInitialized,
    bool? isLoading,
    UserModel? user,
    bool clearUser = false,
    BusinessProfile? business,
    bool? isLocked,
    bool? hasPinConfigured,
    bool? biometricEnabled,
    bool? biometricSupported,
    bool? needsBusinessSetup,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      isInitialized: isInitialized ?? this.isInitialized,
      isLoading: isLoading ?? this.isLoading,
      user: clearUser ? null : (user ?? this.user),
      business: clearUser ? null : (business ?? this.business),
      isLocked: isLocked ?? this.isLocked,
      hasPinConfigured: hasPinConfigured ?? this.hasPinConfigured,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      biometricSupported: biometricSupported ?? this.biometricSupported,
      needsBusinessSetup: needsBusinessSetup ?? this.needsBusinessSetup,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState()) {
    ApiClient.onUnauthorized = () {
      logout();
    };
    ApiClient.onSuspended = (message, reason) {
      handleSuspendedSession(message, reason);
    };
  }

  Future<void> handleSuspendedSession(String message, String reason) async {
    await logout();
    final fullMsg = reason.trim().isNotEmpty
        ? '$message Reason: ${reason.trim()}'
        : message;
    state = state.copyWith(error: fullMsg);
    rootScaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(fullMsg),
        backgroundColor: AppColors.danger,
        duration: const Duration(seconds: 8),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  final LocalAuthentication _localAuth = LocalAuthentication();

  Future<void> initialize() async {
    final userMap = await SecureStorageService.getUserMap();
    final token = await SecureStorageService.getToken();
    final pin = await SecureStorageService.getQuickLockPin();
    final bioEnabled = await SecureStorageService.isBiometricEnabled();

    bool bioSupported = false;
    if (!kIsWeb) {
      try {
        bioSupported = await _localAuth.canCheckBiometrics ||
            await _localAuth.isDeviceSupported();
      } catch (_) {
        bioSupported = false;
      }
    }

    UserModel? restoredUser;
    if (userMap != null && token != null && token.isNotEmpty) {
      restoredUser = UserModel.fromJson(userMap, fallbackToken: token);
    }

    final cachedBiz = OfflineCacheService.getCachedBusinessProfile();
    final restoredBiz =
        cachedBiz != null ? BusinessProfile.fromJson(cachedBiz) : null;

    final shouldLock =
        restoredUser != null && ((pin != null && pin.isNotEmpty) || bioEnabled);

    state = state.copyWith(
      isInitialized: true,
      user: restoredUser,
      business: restoredBiz,
      hasPinConfigured: pin != null && pin.isNotEmpty,
      biometricEnabled: bioEnabled,
      biometricSupported: bioSupported,
      isLocked: shouldLock,
    );

    if (restoredUser != null) {
      refreshProfile();
      fetchBusiness();
    }
  }

  Future<LoginOutcome> login(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data = await ApiClient.post(
        '/api/auth/login',
        data: {'email': email.trim(), 'password': password},
      ) as Map<String, dynamic>;

      if (data['requires2FA'] == true) {
        state = state.copyWith(isLoading: false);
        return LoginOutcome(
          success: false,
          requires2FA: true,
          tempToken: data['tempToken']?.toString(),
          devCode: data['devCode']?.toString(),
          message: data['message']?.toString(),
        );
      }

      final user = UserModel.fromJson(data);
      await SecureStorageService.saveUserMap(user.toJson());
      state = state.copyWith(
        isLoading: false,
        user: user,
        needsBusinessSetup: false,
      );
      await fetchBusiness();
      return const LoginOutcome(success: true);
    } on ApiException catch (e) {
      final fullMsg = (e.code == 'ACCOUNT_SUSPENDED' &&
              e.reason != null &&
              e.reason!.trim().isNotEmpty)
          ? '${e.message}\nReason: ${e.reason!.trim()}'
          : e.message;
      state = state.copyWith(isLoading: false, error: fullMsg);
      return LoginOutcome(success: false, message: fullMsg);
    } catch (e) {
      final msg = e.toString();
      state = state.copyWith(isLoading: false, error: msg);
      return LoginOutcome(success: false, message: msg);
    }
  }

  Future<LoginOutcome> verify2FA({
    required String code,
    String? tempToken,
    String? email,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data = await ApiClient.post(
        '/api/auth/verify-2fa',
        data: {
          'code': code.trim(),
          if (tempToken != null && tempToken.isNotEmpty) 'tempToken': tempToken,
          if (email != null && email.isNotEmpty) 'email': email.trim(),
        },
      ) as Map<String, dynamic>;

      final user = UserModel.fromJson(data);
      await SecureStorageService.saveUserMap(user.toJson());
      state = state.copyWith(isLoading: false, user: user);
      await fetchBusiness();
      return const LoginOutcome(success: true);
    } on ApiException catch (e) {
      final fullMsg = (e.code == 'ACCOUNT_SUSPENDED' &&
              e.reason != null &&
              e.reason!.trim().isNotEmpty)
          ? '${e.message}\nReason: ${e.reason!.trim()}'
          : e.message;
      state = state.copyWith(isLoading: false, error: fullMsg);
      return LoginOutcome(success: false, message: fullMsg);
    } catch (e) {
      final msg = e.toString();
      state = state.copyWith(isLoading: false, error: msg);
      return LoginOutcome(success: false, message: msg);
    }
  }

  Future<LoginOutcome> resend2FA({String? tempToken, String? email}) async {
    try {
      final data = await ApiClient.post(
        '/api/auth/resend-2fa',
        data: {
          if (tempToken != null && tempToken.isNotEmpty) 'tempToken': tempToken,
          if (email != null && email.isNotEmpty) 'email': email.trim(),
        },
      ) as Map<String, dynamic>;
      return LoginOutcome(
        success: true,
        devCode: data['devCode']?.toString(),
        message: data['message']?.toString(),
      );
    } on ApiException catch (e) {
      return LoginOutcome(success: false, message: e.message);
    } catch (e) {
      return LoginOutcome(success: false, message: e.toString());
    }
  }

  Future<LoginOutcome> register({
    required String name,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data = await ApiClient.post(
        '/api/auth/register',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
        },
      ) as Map<String, dynamic>;

      final user = UserModel.fromJson(data);
      await SecureStorageService.saveUserMap(user.toJson());
      state = state.copyWith(
        isLoading: false,
        user: user,
        needsBusinessSetup: true,
      );
      return const LoginOutcome(success: true);
    } on ApiException catch (e) {
      final fullMsg = (e.code == 'ACCOUNT_SUSPENDED' &&
              e.reason != null &&
              e.reason!.trim().isNotEmpty)
          ? '${e.message}\nReason: ${e.reason!.trim()}'
          : e.message;
      state = state.copyWith(isLoading: false, error: fullMsg);
      return LoginOutcome(success: false, message: fullMsg);
    } catch (e) {
      final msg = e.toString();
      state = state.copyWith(isLoading: false, error: msg);
      return LoginOutcome(success: false, message: msg);
    }
  }

  Future<String?> forgotPassword(String email) async {
    try {
      await ApiClient.post(
        '/api/auth/forgot-password',
        data: {'email': email.trim()},
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      await ApiClient.post(
        '/api/auth/reset-password',
        data: {
          'email': email.trim(),
          'code': code.trim(),
          'newPassword': newPassword,
        },
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> refreshProfile() async {
    if (!state.isAuthenticated) return;
    try {
      final data = await ApiClient.get('/api/auth/profile') as Map<String, dynamic>;
      final updated = UserModel.fromJson(data, fallbackToken: state.user?.token);
      await SecureStorageService.saveUserMap(updated.toJson());
      state = state.copyWith(user: updated);
    } catch (_) {
      // Keep cached user when offline
    }
  }

  Future<String?> updateProfile({
    String? name,
    String? email,
    String? phone,
    String? avatar,
    bool? twoFactorEnabled,
    Map<String, dynamic>? appearance,
    String? currentPassword,
    String? newPassword,
  }) async {
    // Apply appearance change optimistically so theme switches feel instant
    if (appearance != null && state.user != null) {
      final nextTheme = appearance['theme']?.toString();
      final nextCompact = appearance['compactMode'] as bool?;
      final optimistic = state.user!.copyWith(
        themeMode: nextTheme ?? state.user!.themeMode,
        compactMode: nextCompact ?? state.user!.compactMode,
      );
      await SecureStorageService.saveUserMap(optimistic.toJson());
      state = state.copyWith(user: optimistic);
    }

    try {
      final data = await ApiClient.put(
        '/api/auth/profile',
        data: {
          if (name != null) 'name': name.trim(),
          if (email != null) 'email': email.trim(),
          if (phone != null) 'phone': phone.trim(),
          'avatar': ?avatar,
          'twoFactorEnabled': ?twoFactorEnabled,
          'appearance': ?appearance,
          if (currentPassword != null && newPassword != null) ...{
            'currentPassword': currentPassword,
            'newPassword': newPassword,
          },
        },
      ) as Map<String, dynamic>;

      final updated = UserModel.fromJson(data, fallbackToken: state.user?.token);
      await SecureStorageService.saveUserMap(updated.toJson());
      state = state.copyWith(user: updated);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> fetchBusiness() async {
    if (!state.isAuthenticated) return;
    try {
      final data = await ApiClient.get('/api/business') as Map<String, dynamic>;
      final biz = BusinessProfile.fromJson(data);
      await OfflineCacheService.saveBusinessProfile(biz.toJson());
      state = state.copyWith(business: biz);
    } catch (_) {
      // Keep cached business when offline
    }
  }

  Future<String?> saveBusiness({
    required String businessName,
    required String businessType,
    required String outfitGender,
    required String city,
    required String currency,
    String address = '',
    String phone = '',
    String taxNumber = '',
    bool isSetup = false,
  }) async {
    try {
      final payload = {
        'businessName': businessName.trim(),
        'businessType': businessType.trim(),
        'outfitGender': outfitGender.toUpperCase(),
        'city': city.trim().isEmpty ? 'Pakistan' : city.trim(),
        'currency': currency,
        'address': address.trim(),
        'phone': phone.trim(),
        'taxNumber': taxNumber.trim(),
      };
      final data = (isSetup
          ? await ApiClient.post('/api/business', data: payload)
          : await ApiClient.put('/api/business', data: payload)) as Map<String, dynamic>;

      final biz = BusinessProfile.fromJson(data);
      await OfflineCacheService.saveBusinessProfile(biz.toJson());
      state = state.copyWith(business: biz, needsBusinessSetup: false);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  void skipBusinessSetup() {
    state = state.copyWith(needsBusinessSetup: false);
  }

  void updateSubscriptionTierLocally(String tier) {
    final current = state.user;
    if (current == null) return;
    final updated = current.copyWith(subscriptionTier: tier);
    SecureStorageService.saveUserMap(updated.toJson());
    state = state.copyWith(user: updated);
  }

  // --- Quick-Lock PIN & Biometrics ---
  Future<void> setQuickLockPin(String? pin) async {
    await SecureStorageService.saveQuickLockPin(pin);
    state = state.copyWith(hasPinConfigured: pin != null && pin.isNotEmpty);
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await SecureStorageService.setBiometricEnabled(enabled);
    state = state.copyWith(biometricEnabled: enabled);
  }

  void lockApp() {
    if (state.hasPinConfigured || state.biometricEnabled) {
      state = state.copyWith(isLocked: true);
    }
  }

  Future<bool> unlockWithPin(String pin) async {
    final stored = await SecureStorageService.getQuickLockPin();
    if (stored != null && stored == pin.trim()) {
      state = state.copyWith(isLocked: false);
      return true;
    }
    return false;
  }

  Future<bool> unlockWithBiometrics() async {
    if (kIsWeb || !state.biometricSupported) return false;
    try {
      final didAuth = await _localAuth.authenticate(
        localizedReason: 'Unlock Threadly Store POS',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
      if (didAuth) {
        state = state.copyWith(isLocked: false);
      }
      return didAuth;
    } catch (_) {
      return false;
    }
  }

  Future<void> logout() async {
    await SecureStorageService.clearAuth();
    await OfflineCacheService.clearAll();
    state = AuthState(
      isInitialized: true,
      hasPinConfigured: state.hasPinConfigured,
      biometricEnabled: state.biometricEnabled,
      biometricSupported: state.biometricSupported,
    );
    rootNavigatorKey.currentState?.popUntil((route) => route.isFirst);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
