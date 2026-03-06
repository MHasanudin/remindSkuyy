import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:remindskuyy/core/routing/app_router.dart';
import 'package:remindskuyy/core/theme/app_theme.dart';
import 'package:remindskuyy/data/repositories/debt_repository.dart';
import 'package:remindskuyy/features/debts/controllers/debt_controller.dart';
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
  late final GoRouter _router;
  late final Listenable _routerListenable;
  final ValueNotifier<int> _routerRefresh = ValueNotifier<int>(0);
  ThemeMode _themeMode = ThemeMode.system;
  bool _isReady = false;

  @override
  void initState() {
    super.initState();
    _controller = DebtController(
      repository: DebtRepository(),
      notificationService: NotificationService(),
    );
    _routerListenable = Listenable.merge([_routerRefresh, _controller]);
    _router = AppRouter.create(
      controller: _controller,
      themeMode: () => _themeMode,
      onThemeModeChanged: _updateThemeMode,
      isReady: () => _isReady,
      refreshListenable: _routerListenable,
    );
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    await Future.wait<void>([
      _controller.initialize(),
      _loadThemeMode(),
      Future<void>.delayed(const Duration(milliseconds: 1400)),
    ]);

    if (!mounted) {
      return;
    }

    setState(() {
      _isReady = true;
    });
    _routerRefresh.value++;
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
    _router.dispose();
    _routerRefresh.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'RemindSkuyy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      routerConfig: _router,
    );
  }
}
