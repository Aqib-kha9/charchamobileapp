import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'config/app_config.dart';
import 'config/theme.dart';
import 'screens/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/main_navigation.dart';
import 'screens/authority/authority_navigation.dart';
import 'services/auth_service.dart';

/// CHARCHA - AI-Powered Hyperlocal Civic Intelligence Platform
/// Mohalle Se Mantralay Tak
Future<void> main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Set default status bar style — dark icons on light backgrounds.
  // Individual screens override this via AnnotatedRegion where needed.
  SystemChrome.setSystemUIOverlayStyle(AppTheme.darkStatusBar);

  // Load environment variables from .env file
  await dotenv.load(fileName: '.env');

  // Initialize app config from environment
  AppConfig.apiBaseUrl = dotenv.env['API_BASE_URL'] ?? AppConfig.apiBaseUrl;
  AppConfig.googleMapsApiKey = dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';

  // Restore any persisted session before launching the UI.
  await AuthService.instance.init();

  runApp(const CharchaApp());
}

/// Root widget for the CHARCHA application.
///
/// Listens to [AuthService] and routes between:
///   splash → login/register → citizen shell OR authority command center.
///
/// Role-based routing (doc §5.1.11): authorities land in the authority app,
/// citizens land in the citizen app. Authorities can switch back to the
/// citizen view for context.
class CharchaApp extends StatelessWidget {
  const CharchaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const _AppRoot(),
    );
  }
}

/// Root stateful widget that drives the app's auth flow.
/// States: splash → login/register → authenticated (role-routed shell).
class _AppRoot extends StatefulWidget {
  const _AppRoot();

  @override
  State<_AppRoot> createState() => _AppRootState();
}

enum _AuthState { splash, login, register, authenticated }

class _AppRootState extends State<_AppRoot> {
  _AuthState _state = _AuthState.splash;

  @override
  void initState() {
    super.initState();
    // If a session was restored during init(), skip straight to the app.
    if (AuthService.instance.isLoggedIn) {
      _state = _AuthState.authenticated;
    }
    AuthService.instance.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    final auth = AuthService.instance;
    if (!auth.isLoggedIn) {
      setState(() => _state = _AuthState.login);
    } else {
      setState(() => _state = _AuthState.authenticated);
    }
  }

  void _onSplashComplete() {
    setState(() => _state = _AuthState.login);
  }

  void _onLoginSuccess() {
    setState(() => _state = _AuthState.authenticated);
  }

  @override
  Widget build(BuildContext context) {
    switch (_state) {
      case _AuthState.splash:
        return SplashScreen(onComplete: _onSplashComplete);
      case _AuthState.login:
        return LoginScreen(
          onLogin: () => _onLoginSuccess(),
          onRegisterTap: () => setState(() => _state = _AuthState.register),
        );
      case _AuthState.register:
        return RegisterScreen(
          onRegister: () => _onLoginSuccess(),
          onLoginTap: () => setState(() => _state = _AuthState.login),
        );
      case _AuthState.authenticated:
        return const _RoleRouter();
    }
  }
}

/// Routes the authenticated user to the correct shell based on role.
///
/// - Authority roles → [AuthorityNavigation] (command center)
/// - Citizen → [MainNavigation] (public app)
class _RoleRouter extends StatelessWidget {
  const _RoleRouter();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AuthService.instance,
      builder: (context, _) {
        final user = AuthService.instance.currentUser;
        if (user == null) {
          return const SizedBox.shrink();
        }
        if (user.isAuthority) {
          return AuthorityNavigation(user: user);
        }
        return MainNavigation(
          user: user,
          onLogout: () => AuthService.instance.logout(),
        );
      },
    );
  }
}
