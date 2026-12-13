// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'tokens.dart';

/// The people drawn in the landing design.
abstract class MuqamFigures {
  static const _dark = '#12284F';

  /// Three characters of the hero capsule: short hair, long hair, curls
  /// with glasses.
  static const characters = [
    '<svg viewBox="0 0 48 48"><path fill="$_dark" d="M7 50c1.5-10 8.5-15 17-15s15.5 5 17 15z"/><circle fill="#fff" cx="24" cy="20" r="8"/><path fill="$_dark" d="M15.6 19c0-6.2 3.8-9.8 8.4-9.8s8.4 3.6 8.4 9.8c-2.2-2.9-5-4.4-8.4-4.4s-6.2 1.5-8.4 4.4z"/></svg>',
    '<svg viewBox="0 0 48 48"><path fill="$_dark" d="M14.5 21c0-7.5 4.3-12 9.5-12s9.5 4.5 9.5 12v13.5c-2.6 1-5 1.4-6.5 1.4V24h-6v11.9c-1.5 0-3.9-.4-6.5-1.4z"/><path fill="$_dark" d="M7 50c1.5-10 8.5-15 17-15s15.5 5 17 15z"/><circle fill="#fff" cx="24" cy="20" r="8"/><path fill="$_dark" d="M15.8 19.5c.8-5.6 4-8.8 8.2-8.8s7.4 3.2 8.2 8.8c-3-1.4-5.4-3.4-7-5.6-1.6 2.6-5 4.6-9.4 5.6z"/></svg>',
    '<svg viewBox="0 0 48 48"><path fill="$_dark" d="M7 50c1.5-10 8.5-15 17-15s15.5 5 17 15z"/><circle fill="#fff" cx="24" cy="20" r="8"/><g fill="$_dark"><circle cx="16.8" cy="16.5" r="3.4"/><circle cx="19.5" cy="12.4" r="3.6"/><circle cx="24" cy="10.8" r="3.8"/><circle cx="28.5" cy="12.4" r="3.6"/><circle cx="31.2" cy="16.5" r="3.4"/></g><g fill="none" stroke="$_dark" stroke-width="1.3"><circle cx="20.6" cy="20.6" r="2.7"/><circle cx="27.4" cy="20.6" r="2.7"/><path d="M23.3 20.6h1.4"/></g></svg>',
  ];

  /// A plain person, used in the walkthrough and the seat that is yours.
  static String person(String color) =>
      '<svg viewBox="0 0 48 48"><circle fill="$color" cx="24" cy="18" r="8.5"/><path fill="$color" d="M8 46c1.5-9 8-14 16-14s14.5 5 16 14z"/></svg>';

  /// "Your skill community": a person in a violet capsule.
  static const squad =
      '<svg viewBox="0 0 200 240"><defs><clipPath id="s"><rect x="10" y="40" width="180" height="200" rx="90"/><rect x="45" y="0" width="110" height="110"/></clipPath></defs><rect x="10" y="40" width="180" height="200" rx="90" fill="#5305FD"/><g clip-path="url(#s)"><g transform="translate(8 -22) scale(4.2)"><path d="M5 46c1.5-10 8.5-15 17-15s15.5 5 17 15z" fill="$_dark"/><path d="M11.5 20c0-7 4.5-11.5 10.5-11.5S32.5 13 32.5 20v11h-21z" fill="$_dark"/><circle cx="22" cy="19" r="8.5" fill="#fff"/><path d="M2 66V45c0-9 8.5-14.5 20-14.5S42 36 42 45V66Z" fill="$_dark"/></g></g></svg>';

  /// "Project teams": a person with glasses in an amber puzzle piece.
  static const project =
      '<svg viewBox="0 0 200 240"><defs><clipPath id="p"><path d="M0 80H70a30 30 0 1 1 60 0H200V240H0V190a30 30 0 1 1 0-60Z"/><rect x="45" y="0" width="110" height="110"/></clipPath></defs><path d="M0 80H70a30 30 0 1 1 60 0H200V240H0V190a30 30 0 1 1 0-60Z" fill="#B45309"/><g clip-path="url(#p)"><g transform="translate(8 -22) scale(4.2)"><path d="M5 46c1.5-10 8.5-15 17-15s15.5 5 17 15z" fill="$_dark"/><circle cx="22" cy="19" r="8.5" fill="#fff"/><path d="M13.2 18.5c0-6 4-9.8 8.8-9.8s8.8 3.8 8.8 9.8c-2.5-3-5.5-4.6-8.8-4.6s-6.3 1.6-8.8 4.6z" fill="$_dark"/><g fill="none" stroke="$_dark" stroke-width="1.2"><circle cx="18.6" cy="19.8" r="2.6"/><circle cx="25.4" cy="19.8" r="2.6"/><path d="M21.2 19.8h1.6"/></g><path d="M2 66V45c0-9 8.5-14.5 20-14.5S42 36 42 45V66Z" fill="$_dark"/></g></g></svg>';
}

/// A round avatar: one of the [MuqamFigures] on a soft background.
class MuqamAvatar extends StatelessWidget {
  final double size;
  final String svg;
  final Color background;
  final Color? ring;
  final double ringWidth;

  const MuqamAvatar({
    required this.size,
    required this.svg,
    this.background = MuqamColors.lapis100,
    this.ring,
    this.ringWidth = 3,
    super.key,
  });

  /// One of the three hero characters.
  factory MuqamAvatar.character(int i, {required double size, Color? ring}) =>
      MuqamAvatar(size: size, svg: MuqamFigures.characters[i % 3], ring: ring);

  /// A plain person; [tone] 0, 1 and 2 are the design's three backgrounds.
  factory MuqamAvatar.person(int tone, {required double size}) => MuqamAvatar(
    size: size,
    svg: MuqamFigures.person('#12284F'),
    background: const [
      MuqamColors.lapis100,
      MuqamColors.turquoise100,
      MuqamColors.slate100,
    ][tone % 3],
  );

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: background,
      border: ring == null ? null : Border.all(color: ring!, width: ringWidth),
    ),
    clipBehavior: Clip.antiAlias,
    child: SvgPicture.string(svg, fit: BoxFit.cover),
  );
}
