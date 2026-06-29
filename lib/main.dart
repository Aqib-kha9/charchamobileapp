import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'config/app_config.dart';
import 'config/theme.dart';
import 'models/app_user.dart';
import 'services/mock_data_service.dart';
import 'screens/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/main_navigation.dart';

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

  runApp(const CharchaApp());
}

/// Root widget for the CHARCHA application.
/// Manages the top-level navigation state: splash → auth → main app.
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
/// States: splash → login/register → authenticated (main navigation).
class _AppRoot extends StatefulWidget {
  const _AppRoot();

  @override
  State<_AppRoot> createState() => _AppRootState();
}

enum _AuthState { splash, login, register, authenticated }

class _AppRootState extends State<_AppRoot> {
  _AuthState _state = _AuthState.splash;
  AppUser _currentUser = MockDataService.currentUser;

  void _onSplashComplete() {
    setState(() => _state = _AuthState.login);
  }

  void _onLoginSuccess() {
    setState(() {
      _state = _AuthState.authenticated;
    });
  }

  void _onLogout() {
    setState(() => _state = _AuthState.login);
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
        return MainNavigation(
          user: _currentUser,
          onLogout: _onLogout,
        );
    }
  }
}
