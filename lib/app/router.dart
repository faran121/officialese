import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/billing/presentation/screens/paywall_screen.dart';
import '../features/cases/presentation/screens/case_timeline_screen.dart';
import '../features/letters/domain/entities/analyzed_letter.dart';
import '../features/letters/presentation/screens/home_screen.dart';
import '../features/letters/presentation/screens/sample_letter_picker_screen.dart';
import '../features/letters/presentation/screens/verdict_screen.dart';
import '../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../features/reminders/presentation/screens/reminders_screen.dart';
import '../features/replies/presentation/screens/reply_review_screen.dart';
import '../features/settings/presentation/controllers/settings_controller.dart';
import '../features/settings/presentation/screens/settings_screen.dart';

abstract final class AppRoutes {
  static const home = '/';
  static const onboarding = '/onboarding';
  static const samples = '/samples';
  static const verdict = '/verdict';
  static const settings = '/settings';
  static const reminders = '/reminders';
  static const reply = '/reply';
  static const caseTimeline = '/case';
  static const paywall = '/paywall';
}

final routerProvider = Provider<GoRouter>((ref) {
  // Watching the flag recreates the router when onboarding completes, which
  // deliberately resets navigation onto Home. The initial value comes from
  // the pre-runApp settings load, so there is no wrong-screen flash.
  final onboarded = ref.watch(
    settingsControllerProvider.select((s) => s.onboardingCompleted),
  );

  return GoRouter(
    initialLocation: onboarded ? AppRoutes.home : AppRoutes.onboarding,
    redirect: (context, state) {
      final goingToOnboarding = state.matchedLocation == AppRoutes.onboarding;
      if (!onboarded && !goingToOnboarding) return AppRoutes.onboarding;
      if (onboarded && goingToOnboarding) return AppRoutes.home;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.samples,
        builder: (context, state) => const SampleLetterPickerScreen(),
      ),
      GoRoute(
        path: AppRoutes.verdict,
        builder: (context, state) => const VerdictScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.reminders,
        builder: (context, state) => const RemindersScreen(),
      ),
      GoRoute(
        path: AppRoutes.reply,
        builder: (context, state) =>
            ReplyReviewScreen(letter: state.extra as AnalyzedLetter?),
      ),
      GoRoute(
        path: AppRoutes.caseTimeline,
        builder: (context, state) =>
            CaseTimelineScreen(letterId: state.extra as String? ?? ''),
      ),
      GoRoute(
        path: AppRoutes.paywall,
        builder: (context, state) => const PaywallScreen(),
      ),
    ],
  );
});
