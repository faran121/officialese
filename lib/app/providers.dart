import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/dio_client.dart';
import '../core/network/network_info.dart';
import '../features/billing/data/repositories/scan_usage_repository_impl.dart';
import '../features/billing/domain/entities/paywall_package.dart';
import '../features/billing/domain/repositories/scan_usage_repository.dart';
import '../features/cases/data/repositories/case_link_repository_impl.dart';
import '../features/cases/domain/repositories/case_link_repository.dart';
import '../features/cases/domain/usecases/suggest_case_links.dart';
import '../features/letters/data/datasources/mock_letter_engine.dart';
import '../features/letters/data/datasources/seed_letter_catalog.dart';
import '../features/letters/data/repositories/letter_repository_impl.dart';
import '../features/letters/domain/repositories/letter_repository.dart';
import '../features/letters/domain/usecases/analyze_letter.dart';
import '../features/reminders/data/repositories/reminder_repository_impl.dart';
import '../features/reminders/domain/repositories/reminder_repository.dart';
import '../features/replies/data/datasources/mock_reply_engine.dart';
import '../features/replies/data/repositories/reply_repository_impl.dart';
import '../features/replies/domain/repositories/reply_repository.dart';
import '../features/replies/domain/usecases/draft_reply.dart';
import '../features/settings/data/repositories/settings_repository_impl.dart';
import '../features/settings/domain/entities/app_settings.dart';
import '../features/settings/domain/repositories/settings_repository.dart';
import '../services/analytics/analytics_service.dart';
import '../services/billing/billing_service.dart';
import '../services/crash/crash_reporting_service.dart';
import '../services/notifications/notification_service.dart';
import '../services/remote_config/remote_config_service.dart';

/// Base providers, wired mock-first: every provider backed by a real external
/// dependency defaults to a mock/fake implementation, and main.dart overrides
/// it to the real one in exactly one place. The whole test suite therefore
/// runs deterministically offline with zero per-test override boilerplate.

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => InMemorySettingsRepository(),
);

/// Settings snapshot loaded before runApp, so the first frame already knows
/// e.g. whether onboarding completed — no flash of the wrong screen while an
/// async load resolves. Overridden in main.dart with the persisted value.
final initialSettingsProvider = Provider<AppSettings>(
  (ref) => const AppSettings(),
);

final networkInfoProvider = Provider<NetworkInfo>(
  (ref) => const AlwaysOnlineNetworkInfo(),
);

/// Whether the device currently has network connectivity. Used only to
/// inform the user and gate features that genuinely need a live backend;
/// viewing already-scanned letters, reminders, and the case timeline all
/// work fully offline since that data is stored locally.
final isOnlineProvider = StreamProvider<bool>(
  (ref) => ref.watch(networkInfoProvider).onConnectivityChanged,
);

/// Supplies the signed-in user's access token to the Dio auth interceptor.
/// Defaults to signed-out; overridden in main.dart once Supabase auth exists.
final accessTokenProvider = Provider<AccessTokenProvider>(
  (ref) =>
      () => null,
);

final dioProvider = Provider<Dio>(
  (ref) => buildDioClient(accessTokenProvider: ref.watch(accessTokenProvider)),
);

/// Understanding engine, mock-first: defaults to the seed-set-driven mock
/// engine; main.dart overrides the data source to the real Edge Function
/// transport once a backend is configured. The repository (parse + validate)
/// is the same in both cases.
final letterRepositoryProvider = Provider<LetterRepository>(
  (ref) => LetterRepositoryImpl(MockLetterEngine()),
);

final analyzeLetterProvider = Provider<AnalyzeLetter>(
  (ref) => AnalyzeLetter(ref.watch(letterRepositoryProvider)),
);

/// Catalog of the bundled sample letters offered while running mock-first.
final seedLetterCatalogProvider = FutureProvider<List<SeedLetterInfo>>(
  (ref) => SeedLetterCatalog().load(),
);

/// Local notifications, mock-first: main.dart overrides to the
/// flutter_local_notifications implementation on a real device.
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => MockNotificationService(),
);

/// Reminder persistence, mock-first: main.dart overrides to the
/// SharedPreferences-backed implementation.
final reminderRepositoryProvider = Provider<ReminderRepository>(
  (ref) => InMemoryReminderRepository(),
);

/// Reply drafting, mock-first: defaults to the original-language mock
/// engine; main.dart overrides the data source to the real draft-reply
/// Edge Function once a backend is configured.
final replyRepositoryProvider = Provider<ReplyRepository>(
  (ref) => const ReplyRepositoryImpl(MockReplyEngine()),
);

final draftReplyProvider = Provider<DraftReply>(
  (ref) => DraftReply(ref.watch(replyRepositoryProvider)),
);

/// Case-link matching. Pure Dart, so no mock/real split — the same logic
/// runs client-side (mock-first) and is mirrored by the link-case function.
final suggestCaseLinksProvider = Provider<SuggestCaseLinks>(
  (ref) => const SuggestCaseLinks(),
);

/// Confirmed case-link persistence, mock-first: main.dart overrides to the
/// SharedPreferences-backed implementation.
final caseLinkRepositoryProvider = Provider<CaseLinkRepository>(
  (ref) => InMemoryCaseLinkRepository(),
);

/// Billing/entitlements, mock-first: main.dart overrides to
/// [RevenueCatBillingService] once a real API key is configured.
final billingServiceProvider = Provider<BillingService>(
  (ref) => MockBillingService(),
);

/// Whether the user currently holds the Pro entitlement. Defaults to `false`
/// while the stream is still loading — a paid feature is never granted
/// speculatively.
final isProProvider = StreamProvider<bool>(
  (ref) => ref.watch(billingServiceProvider).entitlementChanges(),
);

/// Scan usage persistence, mock-first: main.dart overrides to the
/// SharedPreferences-backed implementation.
final scanUsageRepositoryProvider = Provider<ScanUsageRepository>(
  (ref) => InMemoryScanUsageRepository(),
);

/// Purchasable packages for the paywall.
final paywallPackagesProvider = FutureProvider<List<PaywallPackage>>(
  (ref) => ref.watch(billingServiceProvider).fetchPackages(),
);

/// Analytics, mock-first: main.dart overrides to [FirebaseAnalyticsService]
/// once Firebase is configured.
final analyticsServiceProvider = Provider<AnalyticsService>(
  (ref) => MockAnalyticsService(),
);

/// Crash reporting, mock-first: main.dart overrides to
/// [FirebaseCrashReportingService] once Firebase is configured.
final crashReportingServiceProvider = Provider<CrashReportingService>(
  (ref) => MockCrashReportingService(),
);

/// Remote config, mock-first: main.dart overrides to
/// [FirebaseRemoteConfigService] once Firebase is configured.
final remoteConfigServiceProvider = Provider<RemoteConfigService>(
  (ref) => MockRemoteConfigService(),
);
