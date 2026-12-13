// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import 'landing_strings.dart';
import 'landing_widgets.dart';
import 'seat_capsule.dart';

/// The hero: "Your skill completes a team and grows with it.", the seat
/// capsule and the two ways in.
class MuqamLandingHero extends StatelessWidget {
  final MuqamLandingStrings strings;
  final Animation<double> intro;
  final bool web;
  final VoidCallback onStartWithSkill, onCreateTeam, onInviteCode;

  const MuqamLandingHero({
    required this.strings,
    required this.intro,
    required this.web,
    required this.onStartWithSkill,
    required this.onCreateTeam,
    required this.onInviteCode,
    super.key,
  });

  static const gradient = LinearGradient(
    // CSS 160deg: from the top, slightly towards the end.
    begin: Alignment(-0.34, -0.94),
    end: Alignment(0.34, 0.94),
    colors: [MuqamColors.lapis900, MuqamColors.royal800, MuqamColors.royal600],
    stops: [0, 0.55, 1],
  );

  @override
  Widget build(BuildContext context) {
    final text = <Widget>[
      _pill(),
      SizedBox(height: web ? 16 : 12),
      _headline(),
      SizedBox(height: web ? 16 : 12),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 625),
        child: Text(
          strings.lead,
          style: MuqamType.style(
            13,
            color: const Color(0xE6FFFFFF),
            height: 1.75,
          ),
        ),
      ),
    ];
    final visual = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MuqamSeatCapsule(progress: intro, strings: strings, compact: !web),
        SizedBox(height: web ? 20 : 16),
        ExcludeSemantics(
          child: Text(
            strings.seatCaption,
            textAlign: TextAlign.center,
            style: MuqamType.style(13, color: const Color(0xBFFFFFFF)),
          ),
        ),
      ],
    );
    final actions = web
        ? Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              MuqamButton(
                label: strings.startWithSkill,
                onPressed: onStartWithSkill,
                kind: MuqamButtonKind.white,
                height: 52,
                padding: 32,
              ),
              MuqamButton(
                label: strings.createTeam,
                onPressed: onCreateTeam,
                kind: MuqamButtonKind.outline,
                height: 52,
                padding: 32,
              ),
            ],
          )
        : Column(
            spacing: 12,
            children: [
              MuqamButton(
                label: strings.startWithSkill,
                onPressed: onStartWithSkill,
                kind: MuqamButtonKind.white,
                expand: true,
              ),
              MuqamButton(
                label: strings.createTeam,
                onPressed: onCreateTeam,
                kind: MuqamButtonKind.outline,
                expand: true,
              ),
            ],
          );
    final invite = MuqamLink(label: strings.inviteCode, onTap: onInviteCode);

    if (!web) {
      return Container(
        decoration: const BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 32, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ...text,
            const SizedBox(height: 28),
            Center(child: visual),
            const SizedBox(height: 24),
            actions,
            const SizedBox(height: 20),
            Center(child: invite),
          ],
        ),
      );
    }
    return Container(
      decoration: const BoxDecoration(gradient: gradient),
      constraints: const BoxConstraints(minHeight: 520),
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 56),
      alignment: Alignment.center,
      child: MuqamContent(
        maxWidth: MuqamBreakpoints.maxContent - 64,
        child: Row(
          children: [
            Expanded(
              flex: 646,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...text,
                  const SizedBox(height: 28),
                  actions,
                  const SizedBox(height: 20),
                  invite,
                ],
              ),
            ),
            const SizedBox(width: 32),
            Expanded(
              flex: 538,
              child: Center(
                child: FittedBox(fit: BoxFit.scaleDown, child: visual),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill() => Container(
    height: 36,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0x66FFFFFF)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          strings.pill,
          style: MuqamType.style(
            13,
            weight: 500,
            color: MuqamColors.white,
            height: 1,
          ),
        ),
      ],
    ),
  );

  Widget _headline() {
    final size = web ? 56.0 : 24.0;
    final style = MuqamType.style(
      size,
      weight: 600,
      color: MuqamColors.white,
      height: 1.3,
    );
    return Semantics(
      header: true,
      label: '${strings.headline1} ${strings.headline2} ${strings.headline3}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.headline1, style: style),
            Container(
              padding: EdgeInsets.symmetric(horizontal: web ? 14 : 6),
              margin: EdgeInsets.symmetric(vertical: web ? 4 : 2),
              decoration: BoxDecoration(
                color: MuqamColors.turquoise500,
                borderRadius: BorderRadius.circular(web ? 12 : 8),
              ),
              child: Text(
                strings.headline2,
                style: style.copyWith(color: MuqamColors.lapis900),
              ),
            ),
            Text(strings.headline3, style: style),
          ],
        ),
      ),
    );
  }
}
