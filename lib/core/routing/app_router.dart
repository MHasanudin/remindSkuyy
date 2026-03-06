import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:remindskuyy/features/debts/controllers/debt_controller.dart';
import 'package:remindskuyy/features/debts/pages/debt_form_page.dart';
import 'package:remindskuyy/features/debts/pages/debt_list_page.dart';
import 'package:remindskuyy/features/home/pages/home_page.dart';
import 'package:remindskuyy/features/navigation/pages/main_navigation_page.dart';
import 'package:remindskuyy/features/settings/pages/settings_page.dart';
import 'package:remindskuyy/features/splash/pages/splash_page.dart';

class AppRouter {
  static const String splashRouteName = 'splash';
  static const String homeRouteName = 'home';
  static const String debtsRouteName = 'debts';
  static const String createDebtRouteName = 'create-debt';
  static const String editDebtRouteName = 'edit-debt';
  static const String settingsRouteName = 'settings';

  static const String splashPath = '/splash';
  static const String homePath = '/';
  static const String debtsPath = '/debts';
  static const String createDebtPath = '/debts/new';
  static const String editDebtPath = '/debts/edit/:debtId';
  static const String settingsPath = '/settings';
  static const String debtIdParam = 'debtId';

  static String editDebtLocation(String debtId) => '/debts/edit/$debtId';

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
          name: splashRouteName,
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
              name: homeRouteName,
              path: homePath,
              builder: (context, state) => HomePage(
                controller: controller,
                onOpenDebts: (queryParameters) =>
                    context.goDebts(queryParameters: queryParameters),
              ),
            ),
            GoRoute(
              name: debtsRouteName,
              path: debtsPath,
              builder: (context, state) => DebtListPage(controller: controller),
            ),
            GoRoute(
              name: settingsRouteName,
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
          name: createDebtRouteName,
          path: createDebtPath,
          builder: (context, state) => DebtFormPage(controller: controller),
        ),
        GoRoute(
          name: editDebtRouteName,
          path: editDebtPath,
          redirect: (context, state) {
            final debtId = state.pathParameters[debtIdParam];
            if (debtId == null || controller.findDebtById(debtId) == null) {
              return debtsPath;
            }
            return null;
          },
          builder: (context, state) {
            final debtId = state.pathParameters[debtIdParam]!;
            final initial = controller.findDebtById(debtId)!;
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

extension AppRouterNavigation on BuildContext {
  void goHome() => goNamed(AppRouter.homeRouteName);

  void goDebts({Map<String, dynamic>? queryParameters}) => goNamed(
    AppRouter.debtsRouteName,
    queryParameters: queryParameters ?? const <String, dynamic>{},
  );

  void goSettings() => goNamed(AppRouter.settingsRouteName);

  void goCreateDebt() => goNamed(AppRouter.createDebtRouteName);

  void goEditDebt(String debtId) => goNamed(
    AppRouter.editDebtRouteName,
    pathParameters: {AppRouter.debtIdParam: debtId},
  );
}
