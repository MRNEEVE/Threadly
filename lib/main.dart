import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/storage/offline_cache_service.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/threadly_logo.dart';
import 'features/admin/screens/admin_dashboard_screen.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/forgot_password_screen.dart';
import 'features/auth/screens/home_shell.dart';
import 'features/auth/screens/lock_screen.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/onboarding_screen.dart';
import 'features/auth/screens/register_screen.dart';
import 'features/auth/screens/verify_2fa_screen.dart';
import 'features/settings/screens/profile_edit_screen.dart';
import 'features/settings/screens/store_settings_screen.dart';
import 'features/settings/screens/subscription_screen.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.load();
  await OfflineCacheService.init();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const ProviderScope(child: ThreadlyApp()));
}

class ThreadlyApp extends ConsumerStatefulWidget {
  const ThreadlyApp({super.key});

  @override
  ConsumerState<ThreadlyApp> createState() => _ThreadlyAppState();
}

class _ThreadlyAppState extends ConsumerState<ThreadlyApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() => ref.read(authProvider.notifier).initialize());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      final auth = ref.read(authProvider);
      if (auth.isAuthenticated &&
          (auth.hasPinConfigured || auth.biometricEnabled)) {
        ref.read(authProvider.notifier).lockApp();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isDark = authState.user?.themeMode == 'dark';

    return MaterialApp(
      navigatorKey: rootNavigatorKey,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      title: 'Threadly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: _RootGate(authState: authState),
      routes: {
        '/login': (_) => const LoginScreen(),
        '/register': (_) => const RegisterScreen(),
        '/forgot-password': (_) => const ForgotPasswordScreen(),
        '/verify-2fa': (_) => const Verify2FAScreen(),
        '/onboarding': (_) => const OnboardingScreen(),
        '/home': (_) => const HomeShell(),
        '/lock': (_) => const LockScreen(),
        '/subscription': (_) => const SubscriptionScreen(),
        '/store-settings': (_) => const StoreSettingsScreen(),
        '/profile-edit': (_) => const ProfileEditScreen(),
        '/admin': (_) => const AdminDashboardScreen(),
      },
    );
  }
}

class _RootGate extends StatelessWidget {
  const _RootGate({required this.authState});

  final AuthState authState;

  @override
  Widget build(BuildContext context) {
    if (!authState.isInitialized) {
      return const _SplashScreen();
    }
    if (!authState.isAuthenticated) {
      return const LoginScreen();
    }
    if (authState.isLocked) {
      return const LockScreen();
    }
    if (authState.needsBusinessSetup) {
      return const OnboardingScreen();
    }
    return const HomeShell();
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.forestDark,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              ThreadlyLogo(size: 64, color: Colors.white),
              SizedBox(height: 16),
              Text(
                'Threadly',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'AI-Assisted Apparel Store SaaS',
                style: TextStyle(
                  color: Color(0xBBFFFFFF),
                  fontSize: 13,
                ),
              ),
              SizedBox(height: 28),
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
