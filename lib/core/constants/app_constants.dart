/// App-wide constants. No magic numbers or strings at call sites.
abstract final class AppConstants {
  static const appName = 'Officialese';

  /// Free-tier monthly scan allowance. Generous enough to convert someone in
  /// a real moment of need; enforced atomically server-side in consume_scan.
  static const freeMonthlyScanLimit = 5;

  static const requestTimeout = Duration(seconds: 30);

  /// Explanation languages available on the free tier. Pro unlocks the rest.
  static const freeExplanationLanguages = ['en', 'de', 'ur', 'es', 'fr'];

  /// Additional explanation languages unlocked by Pro. Kept separate from
  /// [freeExplanationLanguages] so a language picker can show these with a
  /// lock icon rather than hiding them entirely — the user should see what
  /// upgrading unlocks, not just a shorter list.
  static const proExplanationLanguages = ['pt', 'it', 'ar', 'zh'];

  /// Every explanation language the app supports, free tier first.
  static const allExplanationLanguages = [
    ...freeExplanationLanguages,
    ...proExplanationLanguages,
  ];

  /// Native display name per supported explanation-language code, shown on
  /// the language-first onboarding screen and the settings picker.
  static const explanationLanguageNames = {
    'en': 'English',
    'de': 'Deutsch',
    'ur': 'اردو',
    'es': 'Español',
    'fr': 'Français',
    'pt': 'Português',
    'it': 'Italiano',
    'ar': 'العربية',
    'zh': '中文',
  };

  static const defaultExplanationLanguage = 'en';

  /// Text scale applied when the large-text accessibility option is on.
  static const largeTextScale = 1.3;
}
