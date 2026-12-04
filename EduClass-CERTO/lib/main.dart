import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/app_shell.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  // No Chrome, o sqflite precisa usar a implementação baseada em SQLite/WASM.
  // Em Android/iOS/desktop, a implementação nativa padrão continua sendo usada.
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }
  runApp(const EduClassApp());
}

class EduClassApp extends StatefulWidget {
  const EduClassApp({super.key});

  @override
  State<EduClassApp> createState() => _EduClassAppState();
}

class _EduClassAppState extends State<EduClassApp> {
  final auth = AuthService();
  bool loading = true;
  bool logged = false;
  bool adminMode = false;
  bool isDarkMode = false;

  static const _themePreferenceKey = 'educlass_dark_mode';

  @override
  void initState() {
    super.initState();
    _check();
    _loadThemePreference();
  }

  Future<void> _loadThemePreference() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => isDarkMode = preferences.getBool(_themePreferenceKey) ?? false);
  }

  Future<void> _toggleTheme() async {
    final nextValue = !isDarkMode;
    setState(() => isDarkMode = nextValue);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_themePreferenceKey, nextValue);
  }

  Future<void> _check() async {
    try {
      final professor = await auth.current();
      if (mounted) {
        setState(() {
          logged = professor != null;
          loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }


  void _login() => setState(() { logged = true; adminMode = false; });
  void _adminLogin() => setState(() { logged = true; adminMode = true; });
  Future<void> _logout() async {
    await auth.logout();
    if (!mounted) return;
    setState(() { logged = false; adminMode = false; });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'EduClass',
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: logged
          ? AppShell(
              onLogout: _logout,
              isAdmin: adminMode,
              isDarkMode: isDarkMode,
              onToggleTheme: _toggleTheme,
            )
          : LoginScreen(onLogin: _login, onAdminLogin: _adminLogin),
    );
  }
}
