// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/widgets.dart';

/// Colours of the MUQAM landing design.
abstract class MuqamColors {
  static const lapis950 = Color(0xFF0B1220);
  static const lapis900 = Color(0xFF12284F);
  static const lapis700 = Color(0xFF1E4A8E);
  static const lapis400 = Color(0xFF6AA2F2);
  static const lapis100 = Color(0xFFD6E4FB);
  static const lapis50 = Color(0xFFEEF1F7);
  static const royal600 = Color(0xFF2447E6);
  static const royal800 = Color(0xFF1B2F9E);
  static const turquoise500 = Color(0xFF12A5B0);
  static const turquoise400 = Color(0xFF1CC8D4);
  static const turquoise100 = Color(0xFFD3F4F6);
  static const slate100 = Color(0xFFE6E9EF);
  static const violet600 = Color(0xFF5305FD);
  static const amber700 = Color(0xFFB45309);
  static const ink = Color(0xFF111B2E);
  static const muted = Color(0xFF4D5870);
  static const green600 = Color(0xFF1A7A43);
  static const night = Color(0xFF0C1222);
  static const white = Color(0xFFFFFFFF);

  /// The light wash behind "About us" and "How it works".
  static const wash = Color(0xFFE5EAFC);

  /// The tint of the step that is playing.
  static const stepTint = Color(0x1F2447E6);
  static const trackViolet = Color(0xFFEEE6FF);
  static const trackAmber = Color(0xFFFDF0DC);
}

/// Alexandria, the type of the design, with real weights from its
/// variable axis.
abstract class MuqamType {
  static const family = 'Alexandria';
  static const package = 'muqam_ui';

  static TextStyle style(
    double size, {
    int weight = 400,
    Color color = MuqamColors.ink,
    double height = 1.6,
    TextDecoration? decoration,
  }) => TextStyle(
    fontFamily: family,
    package: package,
    fontSize: size,
    fontWeight: FontWeight.values[(weight ~/ 100 - 1).clamp(0, 8)],
    fontVariations: [FontVariation.weight(weight.toDouble())],
    color: color,
    height: height,
    decoration: decoration,
    decorationColor: color,
    leadingDistribution: TextLeadingDistribution.even,
  );
}

/// Where the phone design ends and the web design starts.
abstract class MuqamBreakpoints {
  static const web = 900.0;
  static const maxContent = 1280.0;

  static bool isWeb(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= web;
}
