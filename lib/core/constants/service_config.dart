/// Feature flags for real third-party service wiring. Every flag defaults
/// to false so a fresh checkout runs fully mock-first with zero external
/// accounts. Flip a flag on only once the corresponding setup is done:
/// - [hasBillingConfig]: a RevenueCat project exists and its public SDK key
///   (client-safe by design — it authorizes purchases only) is supplied.
/// - [hasFirebaseConfig]: `flutterfire configure` has been run against a
///   real Firebase project, generating the native config files
///   (GoogleService-Info.plist / google-services.json) `Firebase.
///   initializeApp()` reads. No credential is guessed or hardcoded here.
abstract final class ServiceConfig {
  static const revenueCatApiKey = String.fromEnvironment('REVENUECAT_API_KEY');

  static const hasBillingConfig = revenueCatApiKey.length > 0;

  static const hasFirebaseConfig = bool.fromEnvironment('FIREBASE_ENABLED');
}
