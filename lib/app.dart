import 'package:flutter/material.dart';
import 'package:remindskuyy/core/theme/app_theme.dart';
import 'package:remindskuyy/data/repositories/debt_repository.dart';
import 'package:remindskuyy/features/debts/controllers/debt_controller.dart';
import 'package:remindskuyy/features/navigation/pages/main_navigation_page.dart';
import 'package:remindskuyy/features/splash/pages/splash_page.dart';
import 'package:remindskuyy/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RemindSkuyyApp extends StatefulWidget {
  const RemindSkuyyApp({super.key});

  @override
  State<RemindSkuyyApp> createState() => _RemindSkuyyAppState();
}

class _RemindSkuyyAppState extends State<RemindSkuyyApp> {
  static const String _themeModeKey = 'theme_mode';

  late final DebtController _controller;
  late final Future<void> _startupFuture;
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _controller = DebtController(
      repository: DebtRepository(),
      notificationService: NotificationService(),
    );
    _controller.initialize();
    _startupFuture = Future.wait<void>([
      Future<void>.delayed(const Duration(milliseconds: 1400)),
      _loadThemeMode(),
    ]);
  }

  Future<void> _loadThemeMode() async {
    final preferences = await SharedPreferences.getInstance();
    final storedMode = preferences.getString(_themeModeKey);

    if (!mounted) {
      return;
    }

    setState(() {
      _themeMode = switch (storedMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
    });
  }

  Future<void> _updateThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) {
      return;
    }

    setState(() {
      _themeMode = mode;
    });

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_themeModeKey, mode.name);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RemindSkuyy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: FutureBuilder<void>(
        future: _startupFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            return MainNavigationPage(
              controller: _controller,
              themeMode: _themeMode,
              onThemeModeChanged: _updateThemeMode,
            );
          }
          return const SplashPage();
        },
      ),
    );
  }
}
