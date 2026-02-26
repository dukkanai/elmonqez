import 'dart:ui';

import 'package:flutter/material.dart';

@immutable
class ElmonqezTokens extends ThemeExtension<ElmonqezTokens> {
  const ElmonqezTokens({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.surface3,
    required this.text,
    required this.muted,
    required this.border,
    required this.primary,
    required this.primaryStrong,
    required this.primarySoft,
    required this.stateCorrectBg,
    required this.stateCorrectFg,
    required this.stateWrongBg,
    required this.stateWrongFg,
    required this.gradientStart,
    required this.gradientEnd,
    required this.space1,
    required this.space2,
    required this.space3,
    required this.space4,
    required this.space5,
    required this.space6,
    required this.space7,
    required this.space8,
    required this.radiusSm,
    required this.radiusMd,
    required this.radiusLg,
    required this.radiusXl,
    required this.navHeight,
    required this.firstCardLift,
    required this.progressHeight,
  });

  final Color bg;
  final Color surface;
  final Color surface2;
  final Color surface3;
  final Color text;
  final Color muted;
  final Color border;

  final Color primary;
  final Color primaryStrong;
  final Color primarySoft;

  final Color stateCorrectBg;
  final Color stateCorrectFg;
  final Color stateWrongBg;
  final Color stateWrongFg;

  final Color gradientStart;
  final Color gradientEnd;

  final double space1;
  final double space2;
  final double space3;
  final double space4;
  final double space5;
  final double space6;
  final double space7;
  final double space8;

  final double radiusSm;
  final double radiusMd;
  final double radiusLg;
  final double radiusXl;

  final double navHeight;
  final double firstCardLift;
  final double progressHeight;

  LinearGradient get gradientPrimary => LinearGradient(
    colors: <Color>[gradientStart, gradientEnd],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const ElmonqezTokens light = ElmonqezTokens(
    bg: Color(0xFFEEF7F6),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFF7F9FC),
    surface3: Color(0xFFEEF2F7),
    text: Color(0xFF1A1A1A),
    muted: Color(0xFF6B7B78),
    border: Color(0xFFDFE6EF),
    primary: Color(0xFF079A7B),
    primaryStrong: Color(0xFF079A7B),
    primarySoft: Color(0xFFE6F4F1),
    stateCorrectBg: Color(0xFFE6F4F1),
    stateCorrectFg: Color(0xFF0F2A25),
    stateWrongBg: Color(0xFFFDEBED),
    stateWrongFg: Color(0xFF7A3F45),
    gradientStart: Color(0xFF079A7B),
    gradientEnd: Color(0xFF86C594),
    space1: 4,
    space2: 8,
    space3: 12,
    space4: 16,
    space5: 20,
    space6: 24,
    space7: 32,
    space8: 40,
    radiusSm: 10,
    radiusMd: 14,
    radiusLg: 18,
    radiusXl: 24,
    navHeight: 92,
    firstCardLift: 48,
    progressHeight: 8,
  );

  static const ElmonqezTokens dark = ElmonqezTokens(
    bg: Color(0xFF0B1E19),
    surface: Color(0xFF102821),
    surface2: Color(0xFF153029),
    surface3: Color(0xFF1B3F36),
    text: Color(0xFFF4F9F8),
    muted: Color(0xFFB0D1C9),
    border: Color(0xFF22324A),
    primary: Color(0xFF079A7B),
    primaryStrong: Color(0xFF079A7B),
    primarySoft: Color(0x2D2DD4BF),
    stateCorrectBg: Color(0x242DD4BF),
    stateCorrectFg: Color(0xFFF4F9F8),
    stateWrongBg: Color(0x29F87171),
    stateWrongFg: Color(0xFFF4F9F8),
    gradientStart: Color(0xFF079A7B),
    gradientEnd: Color(0xFF86C594),
    space1: 4,
    space2: 8,
    space3: 12,
    space4: 16,
    space5: 20,
    space6: 24,
    space7: 32,
    space8: 40,
    radiusSm: 10,
    radiusMd: 14,
    radiusLg: 18,
    radiusXl: 24,
    navHeight: 92,
    firstCardLift: 48,
    progressHeight: 8,
  );

  @override
  ElmonqezTokens copyWith({
    Color? bg,
    Color? surface,
    Color? surface2,
    Color? surface3,
    Color? text,
    Color? muted,
    Color? border,
    Color? primary,
    Color? primaryStrong,
    Color? primarySoft,
    Color? stateCorrectBg,
    Color? stateCorrectFg,
    Color? stateWrongBg,
    Color? stateWrongFg,
    Color? gradientStart,
    Color? gradientEnd,
    double? space1,
    double? space2,
    double? space3,
    double? space4,
    double? space5,
    double? space6,
    double? space7,
    double? space8,
    double? radiusSm,
    double? radiusMd,
    double? radiusLg,
    double? radiusXl,
    double? navHeight,
    double? firstCardLift,
    double? progressHeight,
  }) {
    return ElmonqezTokens(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surface2: surface2 ?? this.surface2,
      surface3: surface3 ?? this.surface3,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      border: border ?? this.border,
      primary: primary ?? this.primary,
      primaryStrong: primaryStrong ?? this.primaryStrong,
      primarySoft: primarySoft ?? this.primarySoft,
      stateCorrectBg: stateCorrectBg ?? this.stateCorrectBg,
      stateCorrectFg: stateCorrectFg ?? this.stateCorrectFg,
      stateWrongBg: stateWrongBg ?? this.stateWrongBg,
      stateWrongFg: stateWrongFg ?? this.stateWrongFg,
      gradientStart: gradientStart ?? this.gradientStart,
      gradientEnd: gradientEnd ?? this.gradientEnd,
      space1: space1 ?? this.space1,
      space2: space2 ?? this.space2,
      space3: space3 ?? this.space3,
      space4: space4 ?? this.space4,
      space5: space5 ?? this.space5,
      space6: space6 ?? this.space6,
      space7: space7 ?? this.space7,
      space8: space8 ?? this.space8,
      radiusSm: radiusSm ?? this.radiusSm,
      radiusMd: radiusMd ?? this.radiusMd,
      radiusLg: radiusLg ?? this.radiusLg,
      radiusXl: radiusXl ?? this.radiusXl,
      navHeight: navHeight ?? this.navHeight,
      firstCardLift: firstCardLift ?? this.firstCardLift,
      progressHeight: progressHeight ?? this.progressHeight,
    );
  }

  @override
  ElmonqezTokens lerp(ThemeExtension<ElmonqezTokens>? other, double t) {
    if (other is! ElmonqezTokens) return this;
    return ElmonqezTokens(
      bg: Color.lerp(bg, other.bg, t) ?? bg,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surface2: Color.lerp(surface2, other.surface2, t) ?? surface2,
      surface3: Color.lerp(surface3, other.surface3, t) ?? surface3,
      text: Color.lerp(text, other.text, t) ?? text,
      muted: Color.lerp(muted, other.muted, t) ?? muted,
      border: Color.lerp(border, other.border, t) ?? border,
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      primaryStrong:
          Color.lerp(primaryStrong, other.primaryStrong, t) ?? primaryStrong,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t) ?? primarySoft,
      stateCorrectBg:
          Color.lerp(stateCorrectBg, other.stateCorrectBg, t) ?? stateCorrectBg,
      stateCorrectFg:
          Color.lerp(stateCorrectFg, other.stateCorrectFg, t) ?? stateCorrectFg,
      stateWrongBg:
          Color.lerp(stateWrongBg, other.stateWrongBg, t) ?? stateWrongBg,
      stateWrongFg:
          Color.lerp(stateWrongFg, other.stateWrongFg, t) ?? stateWrongFg,
      gradientStart:
          Color.lerp(gradientStart, other.gradientStart, t) ?? gradientStart,
      gradientEnd: Color.lerp(gradientEnd, other.gradientEnd, t) ?? gradientEnd,
      space1: lerpDouble(space1, other.space1, t) ?? space1,
      space2: lerpDouble(space2, other.space2, t) ?? space2,
      space3: lerpDouble(space3, other.space3, t) ?? space3,
      space4: lerpDouble(space4, other.space4, t) ?? space4,
      space5: lerpDouble(space5, other.space5, t) ?? space5,
      space6: lerpDouble(space6, other.space6, t) ?? space6,
      space7: lerpDouble(space7, other.space7, t) ?? space7,
      space8: lerpDouble(space8, other.space8, t) ?? space8,
      radiusSm: lerpDouble(radiusSm, other.radiusSm, t) ?? radiusSm,
      radiusMd: lerpDouble(radiusMd, other.radiusMd, t) ?? radiusMd,
      radiusLg: lerpDouble(radiusLg, other.radiusLg, t) ?? radiusLg,
      radiusXl: lerpDouble(radiusXl, other.radiusXl, t) ?? radiusXl,
      navHeight: lerpDouble(navHeight, other.navHeight, t) ?? navHeight,
      firstCardLift:
          lerpDouble(firstCardLift, other.firstCardLift, t) ?? firstCardLift,
      progressHeight:
          lerpDouble(progressHeight, other.progressHeight, t) ?? progressHeight,
    );
  }
}

extension ElmonqezThemeX on BuildContext {
  ElmonqezTokens get tokens {
    final resolved = Theme.of(this).extension<ElmonqezTokens>();
    assert(resolved != null, 'ElmonqezTokens are not attached to ThemeData');
    return resolved ?? ElmonqezTokens.light;
  }
}
