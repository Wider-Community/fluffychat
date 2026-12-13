// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../figures.dart';
import '../muqam_logo.dart';
import '../tokens.dart';
import 'landing_strings.dart';
import 'landing_widgets.dart';

/// The bar at the top: the mark and name, About us, How it works, Join,
/// and Start with your skill. On phones only the mark and Join.
class MuqamLandingTopBar extends StatelessWidget {
  final MuqamLandingStrings strings;
  final bool web;
  final VoidCallback onAbout, onHow, onJoin, onStartWithSkill;

  const MuqamLandingTopBar({
    required this.strings,
    required this.web,
    required this.onAbout,
    required this.onHow,
    required this.onJoin,
    required this.onStartWithSkill,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final brand = Semantics(
      header: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          MuqamLogo(height: web ? 14 : 12),
          Text(
            strings.brand,
            style: MuqamType.style(
              web ? 17 : 15,
              weight: 600,
              color: MuqamColors.white,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
    if (!web) {
      return Container(
        color: MuqamColors.lapis900,
        padding: EdgeInsets.fromLTRB(
          16,
          12 + MediaQuery.paddingOf(context).top,
          16,
          8,
        ),
        child: Row(
          children: [
            brand,
            const Spacer(),
            MuqamLink(label: strings.join, onTap: onJoin),
          ],
        ),
      );
    }
    return Container(
      color: MuqamColors.lapis900,
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: MuqamContent(
        maxWidth: MuqamBreakpoints.maxContent - 64,
        child: Row(
          children: [
            brand,
            const SizedBox(width: 32),
            MuqamLink(
              label: strings.navAbout,
              onTap: onAbout,
              color: const Color(0xE0FFFFFF),
              weight: 400,
              underline: false,
            ),
            const SizedBox(width: 18),
            MuqamLink(
              label: strings.navHow,
              onTap: onHow,
              color: const Color(0xE0FFFFFF),
              weight: 400,
              underline: false,
            ),
            const Spacer(),
            MuqamLink(label: strings.join, onTap: onJoin),
            const SizedBox(width: 20),
            MuqamButton(
              label: strings.startWithSkill,
              onPressed: onStartWithSkill,
            ),
          ],
        ),
      ),
    );
  }
}

/// "About us": the MUQAM mark, the community and its promise.
class MuqamLandingAbout extends StatelessWidget {
  final MuqamLandingStrings strings;
  final bool web;

  const MuqamLandingAbout({
    required this.strings,
    required this.web,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final community = Text(
      strings.aboutCommunity,
      style: MuqamType.style(18, height: 1.5),
    );
    final promise = Text(
      strings.aboutPromise,
      style: MuqamType.style(18, weight: 600, height: 1.5),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            const MuqamLogo(height: 22, color: MuqamColors.lapis900),
            Text(
              strings.brand,
              style: MuqamType.style(
                15,
                weight: 600,
                color: MuqamColors.lapis900,
                height: 1.2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        MuqamKicker(strings.aboutKicker),
        const SizedBox(height: 12),
        if (web)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 14,
            runSpacing: 4,
            children: [
              community,
              Container(width: 1, height: 22, color: const Color(0x664D5870)),
              promise,
            ],
          )
        else ...[
          community,
          promise,
        ],
      ],
    );
  }
}

/// "Two tracks": your skill community and project teams.
class MuqamLandingTracks extends StatelessWidget {
  final MuqamLandingStrings strings;
  final bool web;

  const MuqamLandingTracks({
    required this.strings,
    required this.web,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    Widget card(Color bg, String svg, String title, String body) => Container(
      padding: web
          ? const EdgeInsets.symmetric(horizontal: 24, vertical: 32)
          : const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          SizedBox(
            width: web ? 128 : 104,
            height: web ? 154 : 125,
            child: SvgPicture.string(svg),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: MuqamType.style(15, weight: 600, height: 1.4),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: MuqamType.style(13, color: MuqamColors.muted, height: 1.7),
          ),
        ],
      ),
    );
    return Column(
      children: [
        MuqamKicker(strings.tracksKicker, align: TextAlign.center),
        const SizedBox(height: 8),
        MuqamHeading(strings.tracksHeading, align: TextAlign.center),
        SizedBox(height: web ? 32 : 24),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: web ? 24 : 12,
              children: [
                Expanded(
                  child: card(
                    MuqamColors.trackViolet,
                    MuqamFigures.squad,
                    strings.trackSkillTitle,
                    strings.trackSkillBody,
                  ),
                ),
                Expanded(
                  child: card(
                    MuqamColors.trackAmber,
                    MuqamFigures.project,
                    strings.trackProjectTitle,
                    strings.trackProjectBody,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The closing card: "Have a project missing people on your team?"
class MuqamLandingCta extends StatelessWidget {
  final MuqamLandingStrings strings;
  final bool web;
  final VoidCallback onCreateTeam, onStartWithSkill;

  const MuqamLandingCta({
    required this.strings,
    required this.web,
    required this.onCreateTeam,
    required this.onStartWithSkill,
    super.key,
  });

  static const _stroke =
      'fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"';
  static const _pencil =
      '<svg viewBox="0 0 24 24"><path $_stroke d="M4 20h4L19 9l-4-4L4 16zM13.5 6.5l4 4"/></svg>';
  static const _code =
      '<svg viewBox="0 0 24 24"><path $_stroke d="M9 8l-4 4 4 4M15 8l4 4-4 4"/></svg>';
  static const _plus =
      '<svg viewBox="0 0 24 24"><path fill="none" stroke="#1CC8D4" stroke-width="2" stroke-linecap="round" d="M12 6v12M6 12h12"/></svg>';

  Widget _tile(String svg, {bool dashed = false}) => Container(
    width: 38,
    height: 38,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: const Color(0x14FFFFFF),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(
        color: dashed ? const Color(0x991CC8D4) : const Color(0x4DFFFFFF),
      ),
    ),
    child: SvgPicture.string(svg),
  );

  @override
  Widget build(BuildContext context) {
    final orSkill = MuqamLink(
      label: strings.ctaOrSkill,
      onTap: onStartWithSkill,
      underline: false,
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment(-0.34, -0.94),
          end: Alignment(0.34, 0.94),
          colors: [MuqamColors.lapis900, MuqamColors.royal600],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          PositionedDirectional(
            end: web ? -4 : -40,
            bottom: web ? 16 : -10,
            child: const ExcludeSemantics(
              child: MuqamLogo(
                height: 100,
                color: Color(0x1FFFFFFF),
                spark: Color(0x331CC8D4),
              ),
            ),
          ),
          Padding(
            padding: web
                ? const EdgeInsets.symmetric(horizontal: 48, vertical: 32)
                : const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: [
                      _tile(_pencil),
                      _tile(_code),
                      _tile(_plus, dashed: true),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  child: Text(
                    strings.ctaHeading,
                    style: MuqamType.style(
                      18,
                      weight: 600,
                      color: MuqamColors.white,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  strings.ctaBody,
                  style: MuqamType.style(13, color: const Color(0xE6FFFFFF)),
                ),
                const SizedBox(height: 20),
                if (web)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 28,
                    children: [
                      MuqamButton(
                        label: strings.createTeam,
                        onPressed: onCreateTeam,
                        kind: MuqamButtonKind.sky,
                        padding: 24,
                      ),
                      orSkill,
                    ],
                  )
                else ...[
                  MuqamButton(
                    label: strings.createTeam,
                    onPressed: onCreateTeam,
                    kind: MuqamButtonKind.sky,
                    expand: true,
                  ),
                  const SizedBox(height: 16),
                  Center(child: orSkill),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The footer: About Wider, Privacy, Terms, the other language, and ©.
class MuqamLandingFooter extends StatelessWidget {
  final MuqamLandingStrings strings;
  final bool web;
  final VoidCallback? onAboutWider, onPrivacy, onTerms;
  final VoidCallback onOtherLanguage;

  const MuqamLandingFooter({
    required this.strings,
    required this.web,
    required this.onOtherLanguage,
    this.onAboutWider,
    this.onPrivacy,
    this.onTerms,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final links = Wrap(
      spacing: 18,
      runSpacing: 8,
      children: [
        MuqamLink(
          label: strings.aboutWider,
          onTap: onAboutWider,
          color: MuqamColors.royal600,
          weight: 400,
        ),
        MuqamLink(
          label: strings.privacy,
          onTap: onPrivacy,
          color: MuqamColors.royal600,
          weight: 400,
        ),
        MuqamLink(
          label: strings.terms,
          onTap: onTerms,
          color: MuqamColors.royal600,
          weight: 400,
        ),
        Semantics(
          label: strings.otherLanguage,
          child: MuqamLink(
            label: strings.otherLanguage,
            onTap: onOtherLanguage,
            color: MuqamColors.royal600,
            weight: 400,
          ),
        ),
      ],
    );
    final copy = Text(
      strings.copyright,
      style: MuqamType.style(13, color: MuqamColors.muted),
    );
    return Padding(
      padding: web
          ? const EdgeInsets.fromLTRB(32, 24, 32, 64)
          : const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: web
          ? MuqamContent(
              maxWidth: MuqamBreakpoints.maxContent - 64,
              child: Row(
                children: [
                  Expanded(child: links),
                  copy,
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [links, copy],
            ),
    );
  }
}
