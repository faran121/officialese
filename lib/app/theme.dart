import 'package:flutter/material.dart';

/// Brightness-aware helper for muted text/icons. Identity in light mode;
/// boosts alpha in dark mode so muted content clears WCAG AA contrast against
/// a dark surface at the same nominal alpha chosen against the light one.
/// Every "muted" color in the app routes through this — never a raw
/// withAlpha at a call site.
extension AppColorScheme on ColorScheme {
  Color mutedSurface(int lightAlpha) {
    final alpha = brightness == Brightness.dark
        ? (lightAlpha * 1.8).clamp(0, 255).round()
        : lightAlpha;
    return onSurface.withAlpha(alpha);
  }
}

/// Theme-level colors for the three urgency tiers. Defined once per
/// brightness (plus high-contrast variants) so every verdict banner, list
/// badge, and countdown block agrees — no ad hoc tier colors at call sites.
@immutable
class UrgencyColors extends ThemeExtension<UrgencyColors> {
  const UrgencyColors({
    required this.routine,
    required this.onRoutine,
    required this.actionNeeded,
    required this.onActionNeeded,
    required this.urgent,
    required this.onUrgent,
  });

  final Color routine;
  final Color onRoutine;
  final Color actionNeeded;
  final Color onActionNeeded;
  final Color urgent;
  final Color onUrgent;

  /// Calm, reassuring tones: the verdict banner must lower anxiety, so even
  /// "urgent" reads as serious-but-composed, not alarming.
  static const light = UrgencyColors(
    routine: Color(0xFFD8EEDC),
    onRoutine: Color(0xFF1A4D2B),
    actionNeeded: Color(0xFFFDEBC8),
    onActionNeeded: Color(0xFF5C4300),
    urgent: Color(0xFFF9DAD5),
    onUrgent: Color(0xFF7A1F12),
  );

  static const dark = UrgencyColors(
    routine: Color(0xFF1E3A28),
    onRoutine: Color(0xFFB5E0C0),
    actionNeeded: Color(0xFF4A3A10),
    onActionNeeded: Color(0xFFF5D796),
    urgent: Color(0xFF5A231B),
    onUrgent: Color(0xFFF2B8AE),
  );

  static const lightHighContrast = UrgencyColors(
    routine: Color(0xFFFFFFFF),
    onRoutine: Color(0xFF0B3318),
    actionNeeded: Color(0xFFFFFFFF),
    onActionNeeded: Color(0xFF3D2C00),
    urgent: Color(0xFFFFFFFF),
    onUrgent: Color(0xFF58150B),
  );

  static const darkHighContrast = UrgencyColors(
    routine: Color(0xFF000000),
    onRoutine: Color(0xFFD2F3DB),
    actionNeeded: Color(0xFF000000),
    onActionNeeded: Color(0xFFFFE9B8),
    urgent: Color(0xFF000000),
    onUrgent: Color(0xFFFFD1C7),
  );

  @override
  UrgencyColors copyWith({
    Color? routine,
    Color? onRoutine,
    Color? actionNeeded,
    Color? onActionNeeded,
    Color? urgent,
    Color? onUrgent,
  }) {
    return UrgencyColors(
      routine: routine ?? this.routine,
      onRoutine: onRoutine ?? this.onRoutine,
      actionNeeded: actionNeeded ?? this.actionNeeded,
      onActionNeeded: onActionNeeded ?? this.onActionNeeded,
      urgent: urgent ?? this.urgent,
      onUrgent: onUrgent ?? this.onUrgent,
    );
  }

  @override
  UrgencyColors lerp(UrgencyColors? other, double t) {
    if (other == null) return this;
    return UrgencyColors(
      routine: Color.lerp(routine, other.routine, t)!,
      onRoutine: Color.lerp(onRoutine, other.onRoutine, t)!,
      actionNeeded: Color.lerp(actionNeeded, other.actionNeeded, t)!,
      onActionNeeded: Color.lerp(onActionNeeded, other.onActionNeeded, t)!,
      urgent: Color.lerp(urgent, other.urgent, t)!,
      onUrgent: Color.lerp(onUrgent, other.onUrgent, t)!,
    );
  }
}

/// Builds the app themes. High contrast swaps in Material's high-contrast
/// scheme variant and stronger urgency tokens for anxious or low-vision
/// users; large text is applied at the MediaQuery level in app.dart.
abstract final class AppTheme {
  static const _seed = Color(0xFF2C5F6E);

  static ThemeData light({required bool highContrast}) => _build(
    brightness: Brightness.light,
    highContrast: highContrast,
    urgency: highContrast
        ? UrgencyColors.lightHighContrast
        : UrgencyColors.light,
  );

  static ThemeData dark({required bool highContrast}) => _build(
    brightness: Brightness.dark,
    highContrast: highContrast,
    urgency: highContrast ? UrgencyColors.darkHighContrast : UrgencyColors.dark,
  );

  static ThemeData _build({
    required Brightness brightness,
    required bool highContrast,
    required UrgencyColors urgency,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
      dynamicSchemeVariant: highContrast
          ? DynamicSchemeVariant.fidelity
          : DynamicSchemeVariant.tonalSpot,
      contrastLevel: highContrast ? 1.0 : 0.0,
    );
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      extensions: [urgency],
    );
  }
}
