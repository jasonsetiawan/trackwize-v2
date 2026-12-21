import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/theme/app_colors.dart';
import 'package:trackwize/core/theme/app_palette.dart';
import 'package:trackwize/core/theme/app_theme.dart';

/// WCAG contrast ratio between two colours: 1 (same) to 21 (black on
/// white). Normal-size text needs at least 4.5.
double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final (name, theme, brightness) in [
    ('dark', AppTheme.dark(), Brightness.dark),
    ('light', AppTheme.light(), Brightness.light),
  ]) {
    group('$name theme', () {
      final scheme = theme.colorScheme;
      final colors = theme.extension<AppColors>()!;

      test('has the right brightness, Inter and the app colours', () {
        expect(scheme.brightness, brightness);
        expect(theme.textTheme.bodyMedium!.fontFamily, AppTheme.fontFamily);
        expect(theme.scaffoldBackgroundColor, scheme.surface);
        expect(colors.header, AppPalette.graphite);
      });

      // Each entry: what it is, the text colour, the background behind it.
      final pairs = [
        ('text on background', scheme.onSurface, scheme.surface),
        ('text on cards', scheme.onSurface, scheme.surfaceContainer),
        (
          'secondary text on background',
          scheme.onSurfaceVariant,
          scheme.surface,
        ),
        (
          'secondary text on cards',
          scheme.onSurfaceVariant,
          scheme.surfaceContainer,
        ),
        ('button label', scheme.onPrimary, scheme.primary),
        ('error text', scheme.error, scheme.surface),
        ('income on cards', colors.moneyIn, scheme.surfaceContainer),
        ('income on background', colors.moneyIn, scheme.surface),
        ('expense on cards', colors.moneyOut, scheme.surfaceContainer),
        ('expense on background', colors.moneyOut, scheme.surface),
        ('header text', colors.onHeader, colors.header),
        ('header secondary text', colors.onHeaderMuted, colors.header),
        ('header text on its small cards', colors.onHeader, colors.headerChip),
        ('header income marker', colors.headerMoneyIn, colors.header),
        ('header expense marker', colors.headerMoneyOut, colors.header),
        ('active tab label', colors.onNavActive, colors.navActive),
        ('delete button label', scheme.onError, scheme.error),
        (
          'trash icon on its tinted tile',
          scheme.onErrorContainer,
          scheme.errorContainer,
        ),
        // The snack bars carry a hint of red.
        (
          'snack bar text',
          scheme.onSurface,
          theme.snackBarTheme.backgroundColor!,
        ),
        ('snack bar icon', scheme.error, theme.snackBarTheme.backgroundColor!),
        (
          'text on sheets',
          scheme.onSurface,
          theme.bottomSheetTheme.backgroundColor!,
        ),
      ];
      for (final (what, text, background) in pairs) {
        test('$what is readable (contrast ≥ 4.5)', () {
          expect(contrast(text, background), greaterThanOrEqualTo(4.5));
        });
      }
    });
  }

  test('lerp blends halfway between the two modes', () {
    final dark = AppTheme.dark().extension<AppColors>()!;
    final light = AppTheme.light().extension<AppColors>()!;
    final mid = dark.lerp(light, 0.5);
    expect(mid.moneyIn, Color.lerp(dark.moneyIn, light.moneyIn, 0.5));
    expect(dark.lerp(null, 0.5), same(dark));
  });
}
