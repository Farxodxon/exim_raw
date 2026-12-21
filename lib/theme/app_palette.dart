// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

/// Ilova mavzu palitrasi.
///
/// [light] qiymatlari [AppColors] ranglariga teng, [dark] esa
/// slate/indigo asosidagi qorong'i palitra (WCAG AA kontrastga yaqin).
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.border,
    required this.primaryText,
    required this.secondaryText,
    required this.accent,
    required this.onAccent,
    required this.danger,
    required this.success,
    required this.shadow,
    required this.brand,
    required this.muted,
    required this.chipBlue,
    required this.chipGreen,
    required this.chipOrange,
    required this.chipPurple,
    required this.warning,
    required this.skeletonBase,
    required this.skeletonHighlight,
  });

  final Color background;
  final Color surface;
  final Color surfaceVariant;
  final Color border;
  final Color primaryText;
  final Color secondaryText;
  final Color accent;
  final Color onAccent;
  final Color danger;
  final Color success;
  final Color shadow;
  final Color brand;
  final Color muted;
  final Color chipBlue;
  final Color chipGreen;
  final Color chipOrange;
  final Color chipPurple;
  final Color warning;
  final Color skeletonBase;
  final Color skeletonHighlight;

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceVariant,
    Color? border,
    Color? primaryText,
    Color? secondaryText,
    Color? accent,
    Color? onAccent,
    Color? danger,
    Color? success,
    Color? shadow,
    Color? brand,
    Color? muted,
    Color? chipBlue,
    Color? chipGreen,
    Color? chipOrange,
    Color? chipPurple,
    Color? warning,
    Color? skeletonBase,
    Color? skeletonHighlight,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      border: border ?? this.border,
      primaryText: primaryText ?? this.primaryText,
      secondaryText: secondaryText ?? this.secondaryText,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      danger: danger ?? this.danger,
      success: success ?? this.success,
      shadow: shadow ?? this.shadow,
      brand: brand ?? this.brand,
      muted: muted ?? this.muted,
      chipBlue: chipBlue ?? this.chipBlue,
      chipGreen: chipGreen ?? this.chipGreen,
      chipOrange: chipOrange ?? this.chipOrange,
      chipPurple: chipPurple ?? this.chipPurple,
      warning: warning ?? this.warning,
      skeletonBase: skeletonBase ?? this.skeletonBase,
      skeletonHighlight: skeletonHighlight ?? this.skeletonHighlight,
    );
  }

  @override
  AppPalette lerp(covariant ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) {
      return this;
    }
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      border: Color.lerp(border, other.border, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      success: Color.lerp(success, other.success, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      brand: Color.lerp(brand, other.brand, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      chipBlue: Color.lerp(chipBlue, other.chipBlue, t)!,
      chipGreen: Color.lerp(chipGreen, other.chipGreen, t)!,
      chipOrange: Color.lerp(chipOrange, other.chipOrange, t)!,
      chipPurple: Color.lerp(chipPurple, other.chipPurple, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      skeletonBase: Color.lerp(skeletonBase, other.skeletonBase, t)!,
      skeletonHighlight: Color.lerp(skeletonHighlight, other.skeletonHighlight, t)!,
    );
  }

  static AppPalette light() => const AppPalette(
        background: Color(0xFFF8FAFC),
        surface: Color(0xFFFFFFFF),
        surfaceVariant: Color(0xFFEEF2FF),
        border: Color(0xFFE2E8F0),
        primaryText: Color(0xFF0F172A),
        secondaryText: Color(0xFF64748B),
        accent: Color(0xFF4F46E5),
        onAccent: Color(0xFFFFFFFF),
        danger: Color(0xFFDC2626),
        success: Color(0xFF15803D),
        shadow: Color(0x1A000000),
        brand: Color(0xFF1565C0),
        muted: Color(0xFF9E9E9E),
        chipBlue: Color(0xFF0000FF),
        chipGreen: Color(0xFF008000),
        chipOrange: Color(0xFFFFA500),
        chipPurple: Color(0xFF800080),
        warning: Color(0xFFD97706),
        skeletonBase: Color(0xFFF1F5F9),
        skeletonHighlight: Color(0xFFE2E8F0),
      );

  static AppPalette dark() => const AppPalette(
        background: Color(0xFF0F172A),
        surface: Color(0xFF1E293B),
        surfaceVariant: Color(0xFF334155),
        border: Color(0xFF334155),
        primaryText: Color(0xFFFFFFFF),
        secondaryText: Color(0xFFCBD5E1),
        accent: Color(0xFF4F46E5),
        onAccent: Color(0xFFFFFFFF),
        danger: Color(0xFFEF4444),
        success: Color(0xFF22C55E),
        shadow: Color(0x66000000),
        brand: Color(0xFF60A5FA),
        muted: Color(0xFFCBD5E1),
        chipBlue: Color(0xFF60A5FA),
        chipGreen: Color(0xFF22C55E),
        chipOrange: Color(0xFFFBBF24),
        chipPurple: Color(0xFFA78BFA),
        warning: Color(0xFFFBBF24),
        skeletonBase: Color(0xFF334155),
        skeletonHighlight: Color(0xFF475569),
      );
}

extension AppPaletteExtension on BuildContext {
  AppPalette get palette {
    final extension = Theme.of(this).extension<AppPalette>();
    return extension ?? AppPalette.light();
  }
}
