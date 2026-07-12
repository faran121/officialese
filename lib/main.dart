import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'core/constants/service_config.dart';
import 'core/network/network_info.dart';
import 'features/billing/data/repositories/scan_usage_repository_impl.dart';
import 'features/cases/data/repositories/case_link_repository_impl.dart';
import 'features/reminders/data/repositories/reminder_repository_impl.dart';
import 'features/settings/data/repositories/settings_repository_impl.dart';
import 'services/analytics/firebase_analytics_service.dart';
import 'services/billing/revenuecat_billing_service.dart';
import 'services/crash/crash_reporting_service.dart';
import 'services/crash/firebase_crash_reporting_service.dart';
import 'services/notifications/local_notification_service.dart';
import 'services/remote_config/firebase_remote_config_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final settingsRepository = SharedPreferencesSettingsRepository(prefs);
  // Loaded before runApp so the first frame routes correctly (onboarding vs
  // home) with no async flash.
  final initialSettings = await settingsRepository.load();

  // A failing notification setup must never block launch — reminders then
  // simply don't fire on this device.
  final notificationService = LocalNotificationService();
  unawaited(
    notificationService.initialize().catchError((Object e) {
      debugPrint('notification init failed: $e');
    }),
  );

  // The single place where mock-first provider defaults are overridden to
  // real implementations. Each third-party integration activates only once
  // its own setup is complete (see ServiceConfig) — a fresh checkout with no
  // external accounts still runs the full app against mocks.
  final overrides = <Override>[
    settingsRepositoryProvider.overrideWithValue(settingsRepository),
    initialSettingsProvider.overrideWithValue(initialSettings),
    reminderRepositoryProvider.overrideWithValue(
      SharedPreferencesReminderRepository(prefs),
    ),
    notificationServiceProvider.overrideWithValue(notificationService),
    caseLinkRepositoryProvider.overrideWithValue(
      SharedPreferencesCaseLinkRepository(prefs),
    ),
    scanUsageRepositoryProvider.overrideWithValue(
      SharedPreferencesScanUsageRepository(prefs),
    ),
    networkInfoProvider.overrideWithValue(
      ConnectivityNetworkInfo(Connectivity()),
    ),
  ];

  if (ServiceConfig.hasBillingConfig) {
    try {
      await Purchases.configure(
        PurchasesConfiguration(ServiceConfig.revenueCatApiKey),
      );
      final billingService = RevenueCatBillingService();
      await billingService.initialize();
      overrides.add(billingServiceProvider.overrideWithValue(billingService));
    } catch (e) {
      debugPrint('RevenueCat init failed, falling back to mock billing: $e');
    }
  }

  CrashReportingService crashReportingService = MockCrashReportingService();
  if (ServiceConfig.hasFirebaseConfig) {
    try {
      await Firebase.initializeApp();
      final analyticsService = FirebaseAnalyticsService();
      crashReportingService = FirebaseCrashReportingService();
      await crashReportingService.initialize();
      final remoteConfigService = FirebaseRemoteConfigService();
      await remoteConfigService.initialize();

      overrides.addAll([
        analyticsServiceProvider.overrideWithValue(analyticsService),
        crashReportingServiceProvider.overrideWithValue(crashReportingService),
        remoteConfigServiceProvider.overrideWithValue(remoteConfigService),
      ]);
    } catch (e) {
      debugPrint('Firebase init failed, falling back to mock services: $e');
      crashReportingService = MockCrashReportingService();
    }
  }

  // Route every uncaught error through crash reporting (a no-op in memory
  // until Firebase is configured) instead of only the console, without ever
  // letting a reporting failure itself crash the app.
  final reportingService = crashReportingService;
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    unawaited(
      reportingService.recordError(
        details.exception,
        details.stack ?? StackTrace.current,
        fatal: true,
      ),
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    unawaited(reportingService.recordError(error, stack, fatal: true));
    return true;
  };

  runApp(
    UncontrolledProviderScope(
      container: ProviderContainer(overrides: overrides),
      child: const OfficialeseApp(),
    ),
  );
}
