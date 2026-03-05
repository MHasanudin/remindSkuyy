import 'package:flutter/material.dart';
import 'package:remindskuyy/data/repositories/debt_repository.dart';
import 'package:remindskuyy/features/debts/controllers/debt_controller.dart';
import 'package:remindskuyy/features/debts/pages/debt_list_page.dart';
import 'package:remindskuyy/services/notification_service.dart';

class RemindSkuyyApp extends StatefulWidget {
  const RemindSkuyyApp({super.key});

  @override
  State<RemindSkuyyApp> createState() => _RemindSkuyyAppState();
}

class _RemindSkuyyAppState extends State<RemindSkuyyApp> {
  late final DebtController _controller;

  @override
  void initState() {
    super.initState();
    _controller = DebtController(
      repository: DebtRepository(),
      notificationService: NotificationService(),
    );
    _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      useMaterial3: true,
    );

    return MaterialApp(
      title: 'RemindSkuyy',
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(
        scaffoldBackgroundColor: base.colorScheme.surface,
        appBarTheme: AppBarTheme(
          centerTitle: false,
          elevation: 0,
          scrolledUnderElevation: 0,
          backgroundColor: base.colorScheme.surface,
          foregroundColor: base.colorScheme.onSurface,
          titleTextStyle: base.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: base.colorScheme.onSurface,
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: base.colorScheme.outlineVariant),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: base.colorScheme.surfaceContainerLowest,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: base.colorScheme.outlineVariant),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: base.colorScheme.outlineVariant),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: base.colorScheme.primary, width: 1.4),
          ),
        ),
      ),
      home: DebtListPage(controller: _controller),
    );
  }
}
