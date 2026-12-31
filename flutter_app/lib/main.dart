import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'utils/app_theme.dart';
import 'services/firebase_config.dart';
import 'services/firebase_service.dart';
import 'models/app_state_model.dart';
import 'screens/boot_screen.dart';
import 'screens/register_screen.dart';
import 'screens/login_screen.dart';
import 'screens/main_app_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await initializeDateFormatting('pt_BR', null);
  
  if (FirebaseConfig.isConfigured) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: FirebaseConfig.apiKey,
        authDomain: FirebaseConfig.authDomain,
        projectId: FirebaseConfig.projectId,
        storageBucket: FirebaseConfig.storageBucket,
        messagingSenderId: FirebaseConfig.messagingSenderId,
        appId: FirebaseConfig.appId,
      ),
    );
  }

  runApp(const FinancasProApp());
}

class FinancasProApp extends StatelessWidget {
  const FinancasProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<FirebaseService>(
          create: (_) => FirebaseService(),
        ),
      ],
      child: MaterialApp(
        title: 'Família Pro | Finanças',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const AppRoot(),
      ),
    );
  }
}

class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  bool _isLoading = true;
  bool _isLoggedIn = false;
  AppStateModel? _appState;
  String _currentScreen = 'boot';

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await Future.delayed(const Duration(seconds: 2));
    
    final firebaseService = context.read<FirebaseService>();
    
    if (!FirebaseConfig.isConfigured) {
      setState(() {
        _isLoading = false;
        _currentScreen = 'register';
      });
      return;
    }

    firebaseService.authStateChanges.listen((user) async {
      if (user != null) {
        final state = await firebaseService.loadFromCloud() ??
            await firebaseService.loadFromLocal() ??
            AppStateModel.empty().copyWith(
              userName: user.email?.split('@')[0] ?? 'Usuário',
              userEmail: user.email ?? '',
            );

        setState(() {
          _isLoggedIn = true;
          _appState = state;
          _currentScreen = 'main';
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoggedIn = false;
          _appState = null;
          _currentScreen = 'login';
          _isLoading = false;
        });
      }
    });
  }

  void _handleRegistered(AppStateModel state, String userId) {
    setState(() {
      _isLoggedIn = true;
      _appState = state;
      _currentScreen = 'main';
    });
  }

  void _handleLoggedIn(AppStateModel state, String userId) {
    setState(() {
      _isLoggedIn = true;
      _appState = state;
      _currentScreen = 'main';
    });
  }

  void _handleLogout() async {
    final firebaseService = context.read<FirebaseService>();
    await firebaseService.signOut();
    
    setState(() {
      _isLoggedIn = false;
      _appState = null;
      _currentScreen = 'login';
    });
  }

  void _navigateToLogin() {
    setState(() {
      _currentScreen = 'login';
    });
  }

  void _navigateToRegister() {
    setState(() {
      _currentScreen = 'register';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const BootScreen();
    }

    switch (_currentScreen) {
      case 'register':
        return RegisterScreen(
          onNavigateToLogin: _navigateToLogin,
          onRegistered: _handleRegistered,
        );
      case 'login':
        return LoginScreen(
          onNavigateToRegister: _navigateToRegister,
          onLoggedIn: _handleLoggedIn,
        );
      case 'main':
        return MainAppScreen(
          initialState: _appState ?? AppStateModel.empty(),
          onLogout: _handleLogout,
        );
      default:
        return const BootScreen();
    }
  }
}
