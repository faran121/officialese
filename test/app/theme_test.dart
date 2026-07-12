import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/theme.dart';

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('AppTheme', () {
    for (final highContrast in [false, true]) {
      test('light and dark themes both carry UrgencyColors '
          '(highContrast: $highContrast)', () {
        final light = AppTheme.light(highContrast: highContrast);
        final dark = AppTheme.dark(highContrast: highContrast);

        expect(light.extension<UrgencyColors>(), isNotNull);
        expect(dark.extension<UrgencyColors>(), isNotNull);
        expect(light.brightness, Brightness.light);
        expect(dark.brightness, Brightness.dark);
      });
    }

    test('urgency tier text meets WCAG AA contrast in both modes', () {
      // The standards require checking color decisions in both light and
      // dark mode against actual contrast ratios, not just "uses the theme".
      for (final theme in [
        AppTheme.light(highContrast: false),
        AppTheme.dark(highContrast: false),
        AppTheme.light(highContrast: true),
        AppTheme.dark(highContrast: true),
      ]) {
        final urgency = theme.extension<UrgencyColors>()!;
        final pairs = {
          'routine': (urgency.routine, urgency.onRoutine),
          'actionNeeded': (urgency.actionNeeded, urgency.onActionNeeded),
          'urgent': (urgency.urgent, urgency.onUrgent),
        };
        pairs.forEach((tier, pair) {
          final ratio = _contrastRatio(pair.$1, pair.$2);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason:
                '$tier fails AA in ${theme.brightness}: '
                'ratio ${ratio.toStringAsFixed(2)}',
          );
        });
      }
    });

    test('mutedSurface boosts alpha in dark mode only', () {
      final lightScheme = AppTheme.light(highContrast: false).colorScheme;
      final darkScheme = AppTheme.dark(highContrast: false).colorScheme;

      expect(lightScheme.mutedSurface(140).a, closeTo(140 / 255, 0.01));
      expect(darkScheme.mutedSurface(140).a, closeTo(252 / 255, 0.01));
    });
  });
}
