import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pocketflow/core/constants/app_routes.dart';
import 'package:pocketflow/models/transaction_model.dart';
import 'package:pocketflow/providers/settings_provider.dart';
import 'package:pocketflow/screens/budget/budget_screen.dart';
import 'package:pocketflow/screens/calendar/calendar_screen.dart';
import 'package:pocketflow/screens/dashboard/dashboard_screen.dart';
import 'package:pocketflow/screens/goals/goals_screen.dart';
import 'package:pocketflow/screens/onboarding/onboarding_screen.dart';
import 'package:pocketflow/screens/reports/reports_screen.dart';
import 'package:pocketflow/screens/settings/settings_screen.dart';
import 'package:pocketflow/screens/shell/main_shell.dart';
import 'package:pocketflow/screens/splash/splash_screen.dart';
import 'package:pocketflow/screens/transactions/add_transaction_screen.dart';
import 'package:pocketflow/screens/transactions/transactions_screen.dart';

/// App navigation. The five main tabs live in an indexed-stack shell so
/// their state (scroll positions, filters) survives tab switches.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {
      // The splash screen decides when to move on.
      if (state.matchedLocation == AppRoutes.splash) return null;
      final onboardingDone = ref.read(settingsProvider).onboardingDone;
      final goingToOnboarding =
          state.matchedLocation == AppRoutes.onboarding;
      if (!onboardingDone && !goingToOnboarding) return AppRoutes.onboarding;
      if (onboardingDone && goingToOnboarding) return AppRoutes.dashboard;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.addTransaction,
        builder: (context, state) => AddTransactionScreen(
          existing: state.extra as TransactionModel?,
          initialType: switch (state.uri.queryParameters['type']) {
            'income' => TransactionType.income,
            'expense' => TransactionType.expense,
            _ => null,
          },
        ),
      ),
      GoRoute(
        path: AppRoutes.goals,
        builder: (context, state) => const GoalsScreen(),
      ),
      GoRoute(
        path: AppRoutes.calendar,
        builder: (context, state) => const CalendarScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.dashboard,
              builder: (context, state) => const DashboardScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.transactions,
              builder: (context, state) => const TransactionsScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.budget,
              builder: (context, state) => const BudgetScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.reports,
              builder: (context, state) => const ReportsScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.settings,
              builder: (context, state) => const SettingsScreen(),
            ),
          ]),
        ],
      ),
    ],
  );
});
