/// User-facing app settings. Pure Dart, immutable.
///
/// [explanationLanguage] is the language explanations are written in. It is
/// always independent of a letter's original language — the two are separate
/// variables everywhere in the app, never assumed equal.
class AppSettings {
  const AppSettings({
    this.explanationLanguage = 'en',
    this.largeText = false,
    this.highContrast = false,
    this.darkMode,
    this.onboardingCompleted = false,
    this.remindersEnabled = true,
  });

  final String explanationLanguage;
  final bool largeText;
  final bool highContrast;

  /// null follows the system brightness; true/false forces dark/light.
  final bool? darkMode;

  final bool onboardingCompleted;

  /// Notification preference: when false, no deadline reminder is ever
  /// scheduled for a newly analyzed letter, regardless of confidence.
  final bool remindersEnabled;

  AppSettings copyWith({
    String? explanationLanguage,
    bool? largeText,
    bool? highContrast,
    bool? Function()? darkMode,
    bool? onboardingCompleted,
    bool? remindersEnabled,
  }) {
    return AppSettings(
      explanationLanguage: explanationLanguage ?? this.explanationLanguage,
      largeText: largeText ?? this.largeText,
      highContrast: highContrast ?? this.highContrast,
      darkMode: darkMode != null ? darkMode() : this.darkMode,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.explanationLanguage == explanationLanguage &&
      other.largeText == largeText &&
      other.highContrast == highContrast &&
      other.darkMode == darkMode &&
      other.onboardingCompleted == onboardingCompleted &&
      other.remindersEnabled == remindersEnabled;

  @override
  int get hashCode => Object.hash(
    explanationLanguage,
    largeText,
    highContrast,
    darkMode,
    onboardingCompleted,
    remindersEnabled,
  );
}
