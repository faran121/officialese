# Flutter App Coding Standards

> Standards for building robust, maintainable, production-grade Flutter applications using **Flutter + Riverpod + a clean layered architecture**. These standards apply to data-driven, network-connected apps (not real-time games).

---

## 1. Purpose

This document defines the coding standards, architecture, folder structure, layering rules, dependency rules, and testing expectations for production Flutter app projects.

The goal is to keep every app:

- Easy to understand
- Easy to test
- Easy to extend
- Secure with user and financial data
- Reliable on flaky networks
- Safe for production release on Android and iOS
- Ready for monetization through subscriptions

---

## 2. Recommended Tech Stack

Use the following stack unless the project has a strong reason to differ.

```yaml
Core:
  flutter: latest stable SDK
  dart: latest stable SDK

State Management:
  flutter_riverpod: latest stable
  riverpod_annotation: latest stable, for code-generated providers

Navigation:
  go_router: latest stable

Networking:
  dio: latest stable
  retrofit: latest stable, optional for typed API clients
  web_socket_channel: latest stable, only if realtime is required

Serialization:
  json_serializable: latest stable
  freezed: latest stable, for immutable models and unions

Backend / Auth / Data:
  supabase_flutter: latest stable        # or firebase_core + cloud_firestore if Firebase is chosen
  firebase_auth: latest stable, if Firebase is the chosen backend

Persistence:
  shared_preferences: latest stable       # simple key/value
  flutter_secure_storage: latest stable    # tokens and secrets ONLY
  isar or drift: latest stable, only if structured local data is required

Monetization:
  purchases_flutter (RevenueCat): latest stable

Notifications:
  firebase_messaging: latest stable
  flutter_local_notifications: latest stable

Analytics and Stability:
  firebase_analytics: latest stable
  firebase_crashlytics: latest stable
  firebase_remote_config: latest stable

Utilities:
  intl: latest stable                      # currency, dates, i18n
  connectivity_plus: latest stable         # network awareness

Code Quality:
  flutter_lints: latest stable
  very_good_analysis: optional, for stricter teams
  build_runner: latest stable, for code generation
  actionlint: required for GitHub Actions workflow validation
  swiftlint: required for handwritten iOS Swift
  android lint: required for Android native code and resources
  xcodebuild analyze: required for iOS static analysis
  gitleaks: required for secret scanning
  osv-scanner: required for dependency vulnerability scanning

Testing:
  flutter_test: SDK
  mocktail: latest stable
  fake_async: latest stable, when time-based logic is tested
  integration_test: SDK, for end-to-end flows
```

### Dependency Rules

- **Always use the latest stable version of everything** — Flutter, Dart, Java/JDK, Node.js, Gradle, Xcode, CocoaPods, GitHub Actions, and every package. This is non-negotiable: keep the entire toolchain and dependency graph current.
- Always use the latest stable package version at the time of development.
- Avoid deprecated, unmaintained, or low-score packages.
- Avoid adding a package for small utilities that can be written safely in-house.
- All dependencies must be reviewed before merging.
- Do not use pre-release versions unless approved by the tech lead.
- Run dependency checks regularly:

```bash
flutter pub outdated
flutter pub upgrade --major-versions
flutter analyze
flutter test
actionlint -config-file .github/actionlint.yaml .github/workflows/ci.yml
swiftlint lint --strict
gitleaks dir . --no-banner --redact
osv-scanner scan source --lockfile pubspec.lock
./android/gradlew -p android :app:lintRelease
xcodebuild analyze -workspace ios/Runner.xcworkspace -scheme Runner
```

### Toolchain and Runtime Versions

The "latest stable" rule applies to the build toolchain and CI runtimes, not just
Dart packages. Keep each of these current and never pin to a version that has
entered deprecation:

```text
Flutter        latest stable SDK channel
Dart           latest stable (bundled with Flutter)
Java / JDK     latest LTS supported by the Flutter Android toolchain
Node.js        latest active LTS (GitHub Actions runtime for JS-based actions)
Gradle         latest stable compatible with the Android Gradle Plugin
Android Gradle Plugin  latest stable
Xcode          latest stable supported by the macOS runner
CocoaPods      latest stable, only for plugins that require it
GitHub Actions latest major version of every action (e.g. actions/checkout@v5)
```

Rules:

- Bump GitHub Actions to the latest major version as soon as the current one is
  deprecated. A deprecation warning in the pipeline (for example "Node.js 20 is
  deprecated") must be treated as a required fix, not noise.
- Pin actions to a major version tag (`@v5`), never to a deprecated one.
- Upgrade Java, Node, Gradle, and Xcode on the CI runner promptly when a newer
  stable/LTS is available and supported by Flutter.
- A pipeline must be free of toolchain deprecation warnings before merge.

---

## 3. Architecture Overview

Use a **feature-first, layered (Clean) architecture** with a strict, one-directional dependency rule between layers.

### Main Principle

```text
Flutter UI       = screens, widgets, dialogs, navigation
Riverpod         = app state, dependency injection, controllers
Domain           = business rules, entities, use cases (pure Dart, no Flutter)
Data             = repositories, remote/local data sources, DTOs, mappers
Services         = auth, notifications, analytics, billing, remote config
Tests            = required for every layer
```

### The Dependency Rule (non-negotiable)

Dependencies point **inward only**. Outer layers may depend on inner layers; inner layers must never import outer ones.

```text
Presentation  ->  Domain  <-  Data
                    ^
                 (pure, depends on nothing app-specific)
```

- Presentation (UI + Riverpod controllers) depends on Domain.
- Data (repositories + data sources) depends on Domain (implements its interfaces).
- Domain depends on **nothing** — no Flutter, no Dio, no Supabase. Pure Dart only.
- This makes business logic trivially testable and backend-swappable.

### Recommended Architecture

```text
Presentation Layer
  Flutter screens, widgets, dialogs, routing
  Riverpod controllers (Notifier / AsyncNotifier) and immutable UI state

Domain Layer
  Entities (plain Dart objects)
  Repository interfaces (abstract)
  Use cases (single-responsibility business operations)

Data Layer
  Repository implementations
  Remote data sources (REST, WebSocket, Supabase/Firebase)
  Local data sources (secure storage, cache, local DB)
  DTOs and mappers (DTO <-> Entity)

Service Layer
  Auth, push notifications, analytics, billing, remote config, crash reporting

Core
  Constants, errors, extensions, utils, shared widgets, theming
```

---

## 4. Folder Structure

Use this structure for every Flutter app.

```text
lib/
  main.dart

  app/
    app.dart
    router.dart
    theme.dart
    providers.dart

  core/
    constants/
      app_constants.dart
      api_endpoints.dart
      asset_paths.dart
    errors/
      app_exception.dart
      failure.dart
    network/
      dio_client.dart
      network_info.dart
    extensions/
    utils/
    widgets/                    # shared, app-wide reusable widgets

  services/
    auth/
      auth_service.dart
    notifications/
      notification_service.dart
    analytics/
      analytics_service.dart
    billing/
      billing_service.dart
    remote_config/
      remote_config_service.dart
    crash/
      crash_reporting_service.dart

  features/
    family/                     # example feature
      domain/
        entities/
          family_member.dart
        repositories/
          family_repository.dart        # abstract interface
        usecases/
          add_family_member.dart
      data/
        models/
          family_member_dto.dart
        datasources/
          family_remote_data_source.dart
          family_local_data_source.dart
        repositories/
          family_repository_impl.dart
      presentation/
        controllers/
          family_controller.dart
          family_state.dart
        screens/
          family_screen.dart
        widgets/
          family_member_tile.dart

    schedule/
      domain/
      data/
      presentation/

  shared/
    buttons/
    dialogs/
    models/
```

Test files must mirror the `lib/` structure.

```text
test/
  services/
    auth/
    notifications/
    billing/

  features/
    family/
      domain/
        usecases/
          add_family_member_test.dart
      data/
        repositories/
          family_repository_impl_test.dart
      presentation/
        controllers/
          family_controller_test.dart

  shared/

integration_test/
  app_smoke_test.dart
```

---

## 5. Feature Module Structure

Each feature must be isolated inside its own folder with the three standard layers.

```text
features/example_feature/
  domain/
    entities/
      example_entity.dart        # pure Dart object, no annotations from outer libs
    repositories/
      example_repository.dart    # abstract interface only
    usecases/
      get_examples.dart          # one operation per use case
      create_example.dart

  data/
    models/
      example_dto.dart           # JSON (de)serialization, maps to/from entity
    datasources/
      example_remote_data_source.dart   # talks to API/backend
      example_local_data_source.dart    # cache / local DB
    repositories/
      example_repository_impl.dart      # implements domain interface

  presentation/
    controllers/
      example_controller.dart    # Riverpod Notifier/AsyncNotifier
      example_state.dart         # immutable state (freezed)
    screens/
      example_screen.dart
    widgets/
      example_card.dart
```

---

## 6. Widget and Composition Hierarchy

All UI must be built as small, focused, composable widgets.

### Recommended Hierarchy

```text
Screen (route target)
  Scaffold
    AppBar / custom header
    Body
      Section widgets
        List / Grid widgets
          Item widgets (small, reusable)
    Bottom bar / FAB
  Dialogs / Sheets (shown over the screen)
```

### Widget Rules

- Widgets should be small and focused; prefer many small widgets over one large `build`.
- A widget should own only the UI directly related to itself.
- Do not place networking, billing, or analytics logic inside widgets.
- Keep business logic out of widgets; widgets read state and emit intents to controllers.
- Prefer `const` constructors wherever possible to avoid unnecessary rebuilds.
- Avoid heavy computation inside `build`; compute in the controller or a provider.
- Always dispose controllers, `TextEditingController`s, listeners, and streams.
- Use `select` on providers to rebuild only on the slice of state that changed.

### Example Widget

```dart
class FamilyMemberTile extends StatelessWidget {
  const FamilyMemberTile({
    required this.member,
    required this.onTap,
    super.key,
  });

  final FamilyMember member;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(child: Text(member.initials)),
      title: Text(member.name),
      subtitle: Text(member.role.label),
    );
  }
}
```

### Theming Rules

Every color a widget uses must come from `Theme.of(context)` (or a theme
extension on it) — never a hardcoded `Color(0x...)` or a bare `Colors.grey`
picked because it "looked right" in whichever mode you happened to be coding
in.

- Never hand-pick a fixed `withAlpha(n)`/`withOpacity(n)` value for "muted"
  text or icons and call it done. The same alpha reads meaningfully dimmer
  against a dark surface than a light one — light-on-dark contrast degrades
  faster than dark-on-light at equal alpha, a well-known dark-mode asymmetry,
  and it compounds if the dark surface itself is warm/off-black rather than
  neutral gray. A concrete case from production: 44 call sites across 15
  files used the same `withAlpha(77–120)` tuned against the light theme;
  under the dark theme several dropped under the 4.5:1 WCAG AA minimum
  (as low as 3.37:1) while looking fine on paper. Fix this class of bug once,
  centrally, not per call site: add a brightness-aware helper on your
  `ColorScheme` —

  ```dart
  extension AppColorScheme on ColorScheme {
    // Identity in light mode; boosts alpha in dark mode so muted text/icons
    // clear WCAG AA contrast against a dark surface at the same nominal alpha
    // a designer picked against the light one.
    Color mutedSurface(int lightAlpha) {
      final alpha = brightness == Brightness.dark
          ? (lightAlpha * 1.8).clamp(0, 255).round()
          : lightAlpha;
      return onSurface.withAlpha(alpha);
    }
  }
  ```

  and route every "muted" text/icon color through it (`cs.mutedSurface(140)`)
  instead of a raw `withAlpha` call.
- The same asymmetry applies to borders and dividers: a `surfaceContainerHighest`-
  family color that reads as a subtle light-mode hairline can be nearly
  invisible (contrast ~1.1–1.5) against a dark background. Use the theme's
  dedicated `outline`/`outlineVariant` token for edges instead, in both modes.
- Any new screen, color decision, or "dim this to look disabled" pattern must
  be checked in **both** light and dark theme before it's considered done —
  visually, and ideally against an actual contrast ratio, not just "it's
  using `Theme.of(context)` so it must be fine." Using the theme correctly is
  necessary but not sufficient; the specific alpha/token chosen still needs
  checking in both modes.
- Prefer a small number of theme-level tokens/helpers (background, surface,
  outline, muted-text) reused everywhere over ad hoc per-widget shades —
  every one-off `.withAlpha()` at a call site is a color decision nobody will
  remember to re-check the next time the theme changes.

---

## 7. Naming Conventions

### Files and Folders

Use `snake_case`.

```text
family_member.dart
family_repository_impl.dart
add_family_member.dart
```

### Classes, Enums, and Extensions

Use `PascalCase`.

```dart
class FamilyMember {}
enum MemberRole { admin, parent, child, guardian }
extension MemberRoleX on MemberRole {}
```

### Variables, Methods, and Providers

Use `camelCase`.

```dart
final currentMember = ...;
Future<void> addMember() async {}
final familyControllerProvider = NotifierProvider<FamilyController, FamilyState>(FamilyController.new);
```

### Constants

Use `lowerCamelCase` for Dart constants.

```dart
const maxFamilyMembers = 12;
const requestTimeout = Duration(seconds: 30);
```

---

## 8. Dart and Flutter Coding Conventions

- Prefer `const` constructors whenever possible.
- Prefer `final` over `var` when reassignment is not required.
- Keep methods short and focused.
- Avoid deeply nested logic; use early returns and guard clauses.
- Avoid magic numbers and magic strings; move them into constants or config classes.
- Prefer immutable state objects (use `freezed`).
- Prefer composition over inheritance.
- Avoid business logic inside widgets.
- Avoid networking logic inside controllers; go through repositories and use cases.
- Handle every `Future` — never leave an unawaited future without `unawaited()` and a comment.
- Do not ignore analyzer warnings without a clear, documented reason.
- Always format code before committing:

```bash
dart format .
flutter analyze
```

---

## 9. State Management Standards

Use Riverpod for app-level and feature-level state. Prefer `Notifier` / `AsyncNotifier` (or code-generated providers) over legacy `StateNotifier`.

Good use cases:

- Authentication and session state
- Current user and profile
- Feature data (lists, details) loaded asynchronously
- Form state and validation
- Settings and preferences
- Subscription/entitlement status
- Remote config values

### Rules

- UI never mutates state directly; it calls controller methods (intents).
- Controllers expose immutable state and never reference `BuildContext`.
- Represent async data with `AsyncValue` (loading / data / error) — never ad-hoc booleans.
- Keep one controller per screen or per cohesive feature area.
- Side effects (navigation, snackbars) are triggered from the UI by listening to state, not from inside the controller.
- Never expose a broad, no-questions-asked mutator off a `Notifier`/`StateNotifier`
  (a public `forceX()`/`setState` escape hatch) just so a call site or a test can
  reach in and flip its state. Every real caller of that mutation has a specific,
  narrow reason to change the value — give it a specific, narrow method name
  instead (e.g. `markDevicePurchased()`, called exactly once, right after a real
  purchase call actually succeeds). A generic setter is exactly what lets
  unrelated code (or a bug) flip sensitive state — entitlement/premium flags
  especially — with nothing behind it.

### Provider Wiring: Mock-First, Override-Away-From-Mock

For any provider backed by a real external dependency (a repository hitting a
real backend, a service wrapping a real SDK/plugin), wire it so the provider's
own **default** points at a mock/fake implementation, and the running app
overrides it to the real implementation in exactly one place.

```dart
// billRepositoryProvider's own default:
final billRepositoryProvider = Provider<BillRepository>(
  (ref) => MockBillRepositoryImpl(ref.watch(mockDataSourceProvider)),
);

// main.dart, once, at app startup:
final overrides = <Override>[
  billRepositoryProvider.overrideWithValue(
    SupabaseBillRepositoryImpl(client: Supabase.instance.client),
  ),
  // ...every other real-backend provider, same pattern
];
runApp(UncontrolledProviderScope(
  container: ProviderContainer(overrides: overrides),
  child: const App(),
));
```

Why default-to-mock rather than default-to-real-with-mock-overrides-in-tests:
the entire widget/unit test suite then runs correctly against every provider's
own default with **zero per-test override boilerplate**, deterministically and
offline — a test only needs to override a provider when it specifically wants
to control that dependency's behavior, not just to avoid hitting a real
backend by accident. Keep this convention consistent across every
repository/service provider in the app, including ones (like auth) where it
might be tempting to make the real implementation the default "because it's
more central" — a single exception breaks the "tests never need boilerplate
to stay offline" guarantee for anyone touching that one file.

In tests, override a provider **directly by reference**
(`someProvider.overrideWithValue(...)` or `.overrideWith((ref) => ...)`)
rather than reaching into a private, implementation-detail provider it
depends on internally. If a notifier's internal state genuinely needs to be
driven from a test in a way its public API doesn't support, that's a sign the
public API is missing a real method (see above) — add the narrow method,
don't reach around it.

### Example State and Controller

```dart
@freezed
class FamilyState with _$FamilyState {
  const factory FamilyState({
    @Default(AsyncValue.loading()) AsyncValue<List<FamilyMember>> members,
  }) = _FamilyState;
}

class FamilyController extends Notifier<FamilyState> {
  @override
  FamilyState build() {
    _load();
    return const FamilyState();
  }

  Future<void> _load() async {
    state = state.copyWith(members: const AsyncValue.loading());
    final result = await ref.read(getFamilyMembersProvider)();
    state = state.copyWith(
      members: result.fold(
        (failure) => AsyncValue.error(failure, StackTrace.current),
        (members) => AsyncValue.data(members),
      ),
    );
  }
}
```

---

## 10. Service Standards

Services must hide third-party SDK details from the rest of the app.

### Required Services

```text
AuthService
NotificationService
AnalyticsService
BillingService
RemoteConfigService
CrashReportingService
```

### Service Rules

- Services must be injected using providers.
- Services must be testable through interfaces or abstractions.
- Do not call third-party SDKs directly from screens, widgets, or controllers.
- Keep SDK initialization in one place (a single bootstrap step at app start).
- All service failures should be handled gracefully and never crash the app.

### Example Service Interface

```dart
abstract interface class BillingService {
  Future<void> initialize();
  Future<bool> isSubscribed();
  Future<bool> purchase(String productId);
  Future<void> restorePurchases();
  Stream<bool> entitlementChanges();
}
```

---

## 11. Networking and Data Standards

- All network access goes through a configured `Dio` client in `core/network`.
- Set sensible connect/receive timeouts; never leave them unbounded.
- Centralize headers, base URL, auth-token injection, and refresh in interceptors.
- Map raw responses to DTOs, then map DTOs to domain entities. UI never touches DTOs.
- Repositories return a typed result (`Either<Failure, T>` or a sealed `Result`) — never raw exceptions to the UI.
- Implement retry with backoff for idempotent requests only.
- Respect offline state via `connectivity_plus`; show cached data when available.
- Cache read-heavy data locally and define an explicit invalidation strategy.

### Example Repository Implementation

```dart
class FamilyRepositoryImpl implements FamilyRepository {
  FamilyRepositoryImpl(this._remote, this._local, this._network);

  final FamilyRemoteDataSource _remote;
  final FamilyLocalDataSource _local;
  final NetworkInfo _network;

  @override
  Future<Either<Failure, List<FamilyMember>>> getMembers() async {
    if (!await _network.isConnected) {
      final cached = await _local.getMembers();
      return Right(cached.map((dto) => dto.toEntity()).toList());
    }
    try {
      final dtos = await _remote.fetchMembers();
      await _local.cacheMembers(dtos);
      return Right(dtos.map((dto) => dto.toEntity()).toList());
    } on DioException catch (e) {
      return Left(NetworkFailure(e.message));
    }
  }
}
```

### Computed vs. Stored Fields in a DTO

A DTO's read-side mapping (`toEntity()`) is allowed to **derive** a field from
others instead of persisting it directly — e.g. a `status` enum computed from
a stored `isPaid` boolean plus a comparison of a stored date against
`DateTime.now()`, rather than storing `status` itself. This is often correct:
a "day left until due" style status is inherently time-relative and would go
stale the instant it was written literally.

The catch: this makes the field **not round-trip** the way a caller (or a
test) naturally assumes. Writing an entity with `status: overdue` and a
future due date, then reading it back, can legitimately produce `status:
upcoming` — the write only ever persisted `isPaid`; the DTO recomputed
`status` fresh from the date on the way back out. When a field on a DTO is
computed rather than stored:

- Document it on the DTO's `toEntity()`/mapping method, explicitly, so the
  next person doesn't spend time chasing a "round-trip bug" that's actually
  working as designed.
- Mirror the entity's own computed getters, if it has an equivalent (e.g. a
  domain entity's own `isOverdue` getter) — the DTO and the entity should
  agree on what's stored vs. derived, not each invent their own answer.
- In tests, construct fixtures using whatever the *underlying stored fact*
  actually is (a past/future date, a paid/unpaid flag), not the derived value
  you expect to observe — asserting on the derived value is fine, but driving
  the fixture from it is not.

### Verify Real Backend/SDK Implementations Live, Not by Mocking the SDK

Every repository/service interface will have (at least) two implementations:
a Mock one backed by in-memory/fake data, and a real one backed by an actual
backend or platform plugin (Supabase, a REST API, `speech_to_text`, etc.).

- Unit-test the **Mock** implementation thoroughly — it's pure Dart, fast,
  deterministic, and it's what the rest of the test suite runs against by
  default (see the Provider Wiring convention above).
- Do **not** unit-test the real implementation by mocking the third-party
  SDK's internals (a fake `SupabaseClient`, a fake platform channel). That
  kind of test mostly proves your mock of the SDK behaves the way you assume
  the SDK behaves — it doesn't catch the SDK actually behaving differently
  (a changed error shape, an RLS policy rejecting a call your fake never
  would, a plugin returning null on a real device in a state you didn't
  think to fake).
- Instead, verify the real implementation **live**, against a disposable
  test account/record created for exactly that purpose, and delete it
  afterward (see the Security section for how to do this without leaking
  credentials). This is slower and can't run on every CI push the way a unit
  test can, but it's the only thing that actually proves the real
  integration works — record what you verified and when in project docs so
  it doesn't need re-litigating from scratch next time.

### Postgres/Supabase-Specific Patterns

If the backend is Postgres-based (Supabase or otherwise) and enforces
authorization with Row Level Security:

- **Column-level write restrictions** (e.g. "only a trusted server process,
  never a user's own session, may change this column") can't be expressed in
  an RLS `USING`/`WITH CHECK` clause on UPDATE — RLS policies can't compare
  the new row against the old one. Use a `before update` trigger instead,
  checking `auth.uid() is not null` to distinguish a real user session
  (has a uid) from a service-role call (doesn't), and raise an exception if a
  protected column changed under a real user session.
- **Atomic rate limits/caps** (a daily usage counter, a per-resource cap):
  do the check-and-write in one `security definer` function rather than a
  separate "check, then write" round trip from the client. A rejection
  (`raise exception`) inside the function rolls back everything the function
  did up to that point, including any upsert already performed — this makes
  the whole thing race-safe by construction (two concurrent callers racing
  for the last slot can't both win) with no explicit locking required.
- **Enforce a new cap going forward only, never retroactively.** A `before
  insert` trigger blocks new rows past the limit without touching existing
  ones — a household/account that predates the rule (or was created before a
  downgrade) keeps everything it already has. Nobody already over a new
  limit should ever be removed by the limit showing up later.

---

## 12. Asset Standards

Use clear asset naming.

```text
assets/
  images/
    branding/
      logo.png
    illustrations/
      empty_state.png
  icons/
    home.svg
  fonts/
    Inter-Regular.ttf
```

### Asset Rules

- Compress all images before release; prefer SVG for icons and simple illustrations.
- Use consistent image dimensions and provide required pixel densities.
- Avoid very large transparent PNGs.
- Use centralized asset path constants.

```dart
abstract final class AssetPaths {
  static const logo = 'assets/images/branding/logo.png';
  static const emptyState = 'assets/images/illustrations/empty_state.png';
}
```

---

## 13. Performance Standards

- Profile performance in profile or release mode, not debug mode.
- Use `const` widgets aggressively to cut rebuilds.
- Use `ListView.builder` / `GridView.builder` for long or unbounded lists; never build huge lists eagerly.
- Use `provider.select` and granular providers so a state change rebuilds the minimum subtree.
- Avoid expensive work in `build`; memoize or move it to controllers/providers.
- Paginate large data sets; do not fetch everything at once.
- Cache and downscale network images (`cached_network_image`).
- Dispose controllers, animations, streams, and listeners properly.
- Avoid excessive opacity, blur, and shadows on scrolling screens.

Performance checks before release:

```bash
flutter run --profile
flutter build apk --release
flutter build ipa --release
```

---

## 14. Error Handling Standards

- Do not silently swallow exceptions.
- Convert expected failures into typed app exceptions or `Failure` objects at the data layer.
- Surface user-friendly messages in the UI; never show raw exception strings.
- Log important failures to crash reporting.
- Do not crash the app if analytics, remote config, or billing fail.
- Core flows should degrade gracefully (e.g. show cached data) when non-critical services fail.

```dart
class AppException implements Exception {
  const AppException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'AppException: $message';
}

sealed class Failure {
  const Failure(this.message);
  final String message;
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

class AuthFailure extends Failure {
  const AuthFailure(super.message);
}
```

---

## 15. Testing Standards

Tests are required for every layer.

### Minimum Test Requirements

Each feature or module must include:

```text
Use case tests (domain)
Repository tests (data, with mocked data sources)
Controller tests (presentation, with mocked use cases)
Mapper tests (DTO <-> entity)
Service tests (with mocked SDKs)
Widget tests for key screens and components
Integration tests for critical end-to-end flows
```

### Test Coverage Expectations

- New business logic must have tests.
- Bug fixes must include regression tests.
- Authentication and session logic must be tested.
- Repository success and failure paths must both be tested.
- Subscription/entitlement logic must be tested with mocks.
- Local persistence read/write logic must be tested.
- Form validation logic must be tested.

### Test Naming

Use descriptive test names.

```dart
test('returns cached members when device is offline', () {
  // Arrange

  // Act

  // Assert
});
```

### Example Controller Test

```dart
void main() {
  group('FamilyController', () {
    test('loads members into state on build', () async {
      final getMembers = _MockGetFamilyMembers();
      when(() => getMembers()).thenAnswer((_) async => const Right(<FamilyMember>[]));

      final container = ProviderContainer(overrides: [
        getFamilyMembersProvider.overrideWithValue(getMembers),
      ]);

      final state = container.read(familyControllerProvider);

      expect(state.members.isLoading || state.members.hasValue, isTrue);
    });
  });
}
```

### Repository and Provider Test Patterns

For a repository implementation test, skip the DI container entirely — build
the class directly against its (mock) data source and assert on the returned
result:

```dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final repo = BillRepositoryImpl(MockDataSource.instance);

  test('markPaid marks a bill paid and returns it', () async {
    final created = await repo.createBill(someBill);
    final id = created.fold((_) => throw StateError('expected Right'), (b) => b.id);

    final result = await repo.markPaid(householdId: 'hh1', billId: id);

    expect(result.isRight(), isTrue);
    result.fold(
      (_) => fail('expected Right'),
      (bill) => expect(bill.status, BillStatus.paid),
    );
  });
}
```

For a Riverpod provider test, build a real `ProviderContainer`, always
`addTearDown(container.dispose)`, and `await container.read(x.future)` to
resolve async providers before asserting:

```dart
final container = ProviderContainer(overrides: [/* only what this test controls */]);
addTearDown(container.dispose);

final result = await container.read(someFutureProvider.future);
expect(result, isNotEmpty);
```

If a `Notifier`/`StateNotifier` kicks off async work (e.g. a `SharedPreferences`
read) from its constructor, reading `.state` immediately only observes the
synchronous initial value — the async work hasn't had a chance to run yet.
Let a microtask turn pass before asserting on the *loaded* state:

```dart
final notifier = SomeConfigNotifier();
expect(notifier.state, const SomeConfig()); // still the constructor default

await Future<void>.delayed(Duration.zero); // let the async load resolve
expect(notifier.state.someLoadedField, expectedValue);
```

### Shared Mock/Fixture State Across Tests

A singleton test double (a shared `MockDataSource.instance`, or similar)
persists its state across every `test()` in the same file (and process
isolate) — Dart test files each get their own isolate, but tests *within* one
file share it. Don't rely on a pristine starting count or an assumed-empty
collection; create fresh records with their own generated IDs per test and
assert against those specific IDs, so test order and accumulated state from
earlier tests in the file can't silently change the result.

### Timezone-Safe Fixture Data

Never anchor a test's day/month-boundary assertions to fixture data carrying
a fixed UTC offset (seed timestamps stored as, say, `-04:00`) while querying
with a bare local `DateTime(...)`. The machine actually running the suite can
be many hours off from that fixture's offset, silently shifting which records
land inside the boundary being tested — confirmed in production: a UTC+5
CI/dev machine put a `15:00 -04:00` (EDT) seed event on the *next* calendar
day once converted to local time, breaking a test asserting "today's events"
against fixed seed data. Instead, create the specific records a
boundary/timezone-sensitive test needs using local `DateTime`s constructed
the same way the code under test builds its own boundaries — both sides then
agree by construction, regardless of what timezone the suite happens to run
in.

### Widget-Test Interaction Gotchas

- **`ensureVisible` before tapping anything that might be off-screen.**
  `tester.tap(finder)` computes a widget's current center and dispatches a
  pointer event there without checking whether that position is actually
  inside the visible viewport. A widget inside a `SingleChildScrollView` /
  `ListView` that hasn't been scrolled into view is still "found" by a
  `Finder` — the tap just silently lands nowhere. Call
  `await tester.ensureVisible(finder)` (then settle) before tapping anything
  that could be below the fold.
- **Prefer `.last` over `.first` when a `Finder` matches more than one
  instance mid-transition.** During a route transition, the outgoing
  screen's copy of a shared widget type (e.g. a common back-button widget on
  two stacked screens) can still be in the tree alongside the incoming one
  for a beat. `.last` is the most-recently-inflated, currently-interactive
  instance; `.first` is often the outgoing one about to be disposed —
  tapping it produces a "would not hit test" warning and cascades into
  whatever the tap was supposed to trigger never happening.
- **A widget just inserted this frame may not have its final layout yet.**
  Tapping immediately after confirming a widget exists can compute a
  stale/intermediate center. Add one more settle pump before interacting
  with anything that just appeared, especially right after a deliberately
  bare (non-settling) transition pump used elsewhere in the same test.
- **If a tap mysteriously misses a widget with correct-looking geometry,**
  try swapping the test's root wrapper from `Scaffold` to a bare `Material`
  before assuming it's a timing issue — a `Stack` + `Positioned.fill`
  overlay nested inside a `Scaffold`'s body has been observed to silently
  absorb `tester.tap()`'s pointer event in some tree shapes.
- **A modal bottom sheet whose content might exceed its available height
  needs both an explicit bounded height from an ancestor** (e.g.
  `ConstrainedBox(constraints: BoxConstraints(maxHeight: ...))`) **and** a
  `SingleChildScrollView` around the content. `SingleChildScrollView` alone,
  without a bounded ancestor, just reports its child's full unconstrained
  natural size instead of clipping/scrolling — content can end up findable
  by a `Finder` but positioned entirely outside the actual viewport,
  untappable.

### Live Integration-Test Gotchas

- `IntegrationTestWidgetsFlutterBinding` does not route its own captured
  exceptions through the static `FlutterError.onError` field — installing a
  custom handler there will never see them, even though
  `tester.takeException()` reliably returns them. Poll `takeException()`
  directly (e.g. after every action inside a stress-test loop) rather than
  relying on a custom error hook to diagnose a live-device test failure.
- A single-frame `RenderFlex overflowed` warning that fires only during a
  deliberately-artificial rapid-input stress test (faster than any real user
  could tap) is a `kDebugMode`-only paint-time assertion — compiled out of
  release builds entirely. It is not the same category of problem as an
  uncaught `setState() called during build` Zone error, which crashes the
  whole app in every build mode. When a stress test exists specifically to
  guard against one particular past crash, scope its pass/fail check to that
  crash's actual signature (or explicitly allow a known-benign transient
  assertion, with a comment explaining why and a live-verified basis for
  calling it benign) instead of failing on any exception whatsoever —
  otherwise the test can't distinguish "the real bug came back" from "an
  artifact of tapping faster than physically possible."

---

## 16. Pull Request Checklist

Before creating a pull request, confirm:

```text
[ ] Code is formatted with dart format
[ ] flutter analyze passes with no warnings or infos
[ ] flutter test passes
[ ] Generated code (freezed/json) is up to date (build_runner ran)
[ ] No unused files, assets, or dependencies
[ ] No hardcoded production secrets or API keys
[ ] New logic has tests; bug fixes have regression tests
[ ] UI works on small and large devices and in dark mode
[ ] App behaves correctly offline / on slow networks
[ ] Loading, empty, and error states are handled for every async screen
[ ] Error handling is included where needed
[ ] Public methods/classes are documented when useful
[ ] GitHub Actions workflow passes all mandatory quality gates
[ ] GitHub Actions build artifacts are generated successfully
```

---

## 17. Git and Branching Standards

### Branch Naming

```text
feature/family-roster
fix/token-refresh-loop
refactor/notification-service
chore/update-dependencies
```

### Commit Messages

Use short, clear commit messages (Conventional Commits).

```text
feat: add family roster screen
fix: prevent infinite token refresh on 401
refactor: move billing logic into billing service
test: add family repository offline tests
chore: update flutter dependencies
```

---

## 18. Documentation Rules

Document code when it explains why something exists, not what the code obviously does.

Good comment:

```dart
// Refresh runs once per 401; a second failure logs the user out to avoid a loop.
final shouldRetry = isUnauthorized && !alreadyRetried;
```

Bad comment:

```dart
// Sets loading to true.
isLoading = true;
```

Each feature module should include a short `README.md` when the domain rules are not obvious.

---

## 19. Security and Privacy Rules

These are critical for an app handling personal, family, and financial data.

- **Never hardcode API keys, secrets, tokens, or backend credentials in source files.** Load them from environment-specific config (`--dart-define`, build flavors, or remote config).
- **No third-party SDK secret (Anthropic, Plaid, payment, etc.) may live in the Flutter app.** Such calls must route through a trusted backend (e.g. Supabase Edge Functions); the app calls your backend, never the third party directly.
- Store auth tokens and sensitive values only in `flutter_secure_storage` — never in `shared_preferences`.
- Never store full card numbers, full bank account numbers, or raw passwords. Store only display-safe fragments (e.g. last 4 digits).
- Transmit all data over HTTPS/TLS only.
- Do not log personal, financial, or authentication data.
- Collect the minimum data necessary; obtain clear consent where required.
- For apps handling children's or family data, follow applicable child-privacy and parental-consent rules.
- Follow Apple App Store and Google Play policy requirements, including data-safety disclosures.
- Provide a working in-app data-deletion path that truly removes the user's data.

### Handling Secrets During Live Verification

Verifying a real backend implementation live (see the Networking and Data
Standards section) means briefly holding real credentials — handle them so
nothing leaks into a persisted or visible record:

- Never print a raw service-role key, API key, or access token to a terminal
  whose output gets logged, shared, or committed anywhere. Fetch such
  secrets directly into a gitignored scratch file with restrictive
  permissions (`umask 177`), reference the file (not the value) in later
  commands, and delete it immediately once the verification is done — even
  if the verification fails partway through.
- Prefer a project's own read-only CLI/tooling (e.g. a database query
  command that already carries authenticated context) over extracting a raw
  management/admin token, whenever the tooling can answer the question
  without one.
- Use disposable, clearly-named test accounts and records created through an
  admin-only path for the live check, and delete every one of them — and
  anything they touched — at the end of the same session. A live-verification
  pass should leave zero trace in the real project afterward; leftover test
  accounts accumulate and eventually get mistaken for real data.

---

## 20. Recommended Feature README Template

Each feature can include a small README using this format.

```markdown
# Feature Name

## Purpose
Briefly explain what the feature does and why it exists.

## Domain
- Entities
- Use cases
- Business rules that are not obvious

## Data
- Remote sources (endpoints, backend tables)
- Local cache strategy and invalidation

## Presentation
- Screens
- Controllers and the state they expose

## Tests
- Use case tests
- Repository tests
- Controller tests
- Widget tests
```

---

## 21. CI/CD Pipeline Standards

Every project must include a repository-level `.github/workflows/ci.yml`.
GitHub Actions is the required CI/CD runner, and pull requests must not be
merged while a mandatory workflow job is failing.

### Required Pipeline Stages

The pipeline must run these stages in order:

```text
Checkout
Sanity Checks
Dependency Validation
Code Generation Check
Code Quality
Automated Tests and Coverage
Android Release Build
iOS Release Build
Signed Distribution Build, when credentials are available
Artifact Publication
```

### Sanity Checks

Sanity checks must fail the build when:

- Required files such as `pubspec.yaml`, `pubspec.lock`, or
  `.github/workflows/ci.yml` are missing.
- Generated files, build output, editor state, signing files, or credentials
  have been committed.
- The Flutter or Dart toolchain is unavailable.
- The lockfile cannot reproduce the dependency graph.
- Obvious private keys, production API keys, or secrets are present in source.

### Code Generation Check

When the project uses `freezed`/`json_serializable`/`riverpod_annotation`:

```bash
dart run build_runner build --delete-conflicting-outputs
git diff --exit-code   # fails if generated files are stale
```

### Code Quality Gates

The pipeline must run:

```bash
dart format --output=none --set-exit-if-changed .
actionlint -config-file .github/actionlint.yaml .github/workflows/ci.yml
flutter analyze --fatal-infos --fatal-warnings
flutter pub outdated
swiftlint lint --strict
gitleaks dir . --no-banner --redact
osv-scanner scan source --lockfile pubspec.lock
./android/gradlew -p android :app:lintRelease
xcodebuild analyze -workspace ios/Runner.xcworkspace -scheme Runner
```

Warnings, analyzer infos, formatting differences, and dependency resolution
failures must fail the pipeline. Outdated dependency output must be reviewed;
direct dependencies should remain on the latest compatible stable versions.

### Test and Coverage Gates

- Run the complete test suite with `flutter test --coverage`.
- Archive `coverage/lcov.info` for every successful pipeline.
- Enforce a project-defined minimum line-coverage threshold.
- Increase the threshold as meaningful coverage improves; never reduce it only
  to make a failing build pass.
- Bug fixes and new business logic must include regression tests before merge.

### Build and Artifact Rules

- Build an Android release APK or App Bundle on every main pipeline.
- Build an unsigned iOS release app/archive for compile validation on a macOS
  agent.
- Build a signed IPA only on protected branches and only after approval through
  a protected GitHub Environment with signing credentials available.
- Never place signing certificates, provisioning profiles, keystores, API
  credentials, or production secrets in the repository or workflow file.
- Upload release binaries, quality reports, and coverage as Actions artifacts.
- Use build timeouts, timestamped logs, and concurrent-build protection.

### Self-Hosted GitHub Actions Runner Requirements

The dedicated macOS GitHub Actions runner must provide:

```text
Flutter and Dart on PATH
Xcode and Swift Package Manager; CocoaPods only for plugins that require fallback
Android SDK and accepted licenses
Java version required by the Flutter Android toolchain
Actionlint, SwiftLint, Gitleaks, and OSV-Scanner on PATH
Apple signing credentials isolated in a dedicated keychain when needed
```

Pipeline configuration must stay deterministic and non-interactive. Local
developer checks should mirror the GitHub Actions quality gates so failures are found
before code is pushed.

---

## 22. Final Rules

The project must follow these non-negotiable rules:

```text
Keep UI inside Flutter widgets.
Keep app state inside Riverpod controllers.
Keep business rules inside the Domain layer (pure Dart).
Keep networking and persistence inside the Data layer.
Keep auth/notifications/analytics/billing inside services.
Keep every feature inside its own folder with domain/data/presentation layers.
Keep dependencies pointing inward only.
Keep every layer tested.
Keep every provider's own default pointed at a mock; override to real implementations in one place.
Keep all colors routed through the theme, checked in both light and dark mode.
Keep real backend/SDK implementations verified live, never by mocking the SDK.
Keep all secrets out of the app and on a trusted backend.
Keep dependencies and the entire toolchain (Flutter, Java, Node, Gradle, Xcode, GitHub Actions) latest stable.
Keep code simple, readable, and maintainable.
Keep the GitHub Actions workflow green before merge.
```
