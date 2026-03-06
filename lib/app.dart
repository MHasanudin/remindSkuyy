import 'package:flutter/material.dart';
import 'package:remindskuyy/core/theme/app_theme.dart';
import 'package:remindskuyy/data/repositories/debt_repository.dart';
import 'package:remindskuyy/features/debts/controllers/debt_controller.dart';
import 'package:remindskuyy/features/navigation/pages/main_navigation_page.dart';
import 'package:remindskuyy/features/splash/pages/splash_page.dart';
import 'package:remindskuyy/services/notification_service.dart';

class RemindSkuyyApp extends StatefulWidget {
  const RemindSkuyyApp({super.key});

  @override
  State<RemindSkuyyApp> createState() => _RemindSkuyyAppState();
}

class _RemindSkuyyAppState extends State<RemindSkuyyApp> {
  late final DebtController _controller;
  late final Future<void> _startupFuture;

  @override
  void initState() {
    super.initState();
    _controller = DebtController(
      repository: DebtRepository(),
      notificationService: NotificationService(),
    );
    _controller.initialize();
    _startupFuture = Future<void>.delayed(const Duration(milliseconds: 1400));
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
      themeMode: ThemeMode.system,
      home: FutureBuilder<void>(
        future: _startupFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            return MainNavigationPage(controller: _controller);
          }
          return const SplashPage();
        },
      ),
    );
  }
}
