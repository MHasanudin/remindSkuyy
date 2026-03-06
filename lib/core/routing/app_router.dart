import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:remindskuyy/data/models/debt_item.dart';
import 'package:remindskuyy/features/debts/controllers/debt_controller.dart';
import 'package:remindskuyy/features/debts/pages/debt_form_page.dart';
import 'package:remindskuyy/features/debts/pages/debt_list_page.dart';
import 'package:remindskuyy/features/home/pages/home_page.dart';
import 'package:remindskuyy/features/navigation/pages/main_navigation_page.dart';
import 'package:remindskuyy/features/settings/pages/settings_page.dart';
import 'package:remindskuyy/features/splash/pages/splash_page.dart';

class AppRouter {
  static const String splashPath = '/splash';
  static const String homePath = '/';
  static const String debtsPath = '/debts';
  static const String debtFormPath = '/debts/form';
  static const String settingsPath = '/settings';

  static GoRouter create({
    required DebtController controller,
    required ThemeMode Function() themeMode,
    required ValueChanged<ThemeMode> onThemeModeChanged,
    required bool Function() isReady,
    required Listenable refreshListenable,
  }) {
    return GoRouter(
      initialLocation: splashPath,
      refreshListenable: refreshListenable,
      redirect: (context, state) {
        final isSplash = state.matchedLocation == splashPath;

        if (!isReady()) {
          return isSplash ? null : splashPath;
        }

        if (isSplash) {
          return homePath;
        }

        return null;
      },
      routes: [
        GoRoute(
          path: splashPath,
          builder: (context, state) => const SplashPage(),
        ),
        ShellRoute(
          builder: (context, state, child) {
            return MainNavigationPage(
              selectedIndex: _selectedIndexFor(state.uri.path),
              child: child,
            );
          },
          routes: [
            GoRoute(
              path: homePath,
              builder: (context, state) => HomePage(
                controller: controller,
                onOpenDebts: () => context.go(debtsPath),
              ),
            ),
            GoRoute(
              path: debtsPath,
              builder: (context, state) => DebtListPage(controller: controller),
            ),
            GoRoute(
              path: settingsPath,
              builder: (context, state) => SettingsPage(
                controller: controller,
                themeMode: themeMode(),
                onThemeModeChanged: onThemeModeChanged,
              ),
            ),
          ],
        ),
        GoRoute(
          path: debtFormPath,
          builder: (context, state) {
            final initial = state.extra is DebtItem
                ? state.extra as DebtItem
                : null;
            return DebtFormPage(controller: controller, initial: initial);
          },
        ),
      ],
    );
  }

  static int _selectedIndexFor(String location) {
    if (location.startsWith(settingsPath)) {
      return 2;
    }
    if (location.startsWith(debtsPath)) {
      return 1;
    }
    return 0;
  }
}
