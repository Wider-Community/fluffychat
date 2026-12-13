// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import 'hero_section.dart';
import 'how_it_works.dart';
import 'landing_sections.dart';
import 'landing_strings.dart';
import 'landing_widgets.dart';

/// What the landing page's buttons and links do. The app decides; the
/// MUQAM Admin Portal can reuse the page with its own actions.
class MuqamLandingActions {
  /// "Start with your skill" (top bar, hero, CTA).
  final VoidCallback onStartWithSkill;

  /// "Create a team for your project" (hero, CTA).
  final VoidCallback onCreateTeam;

  /// "Have an invite code?"
  final VoidCallback onInviteCode;

  /// "Join" in the top bar.
  final VoidCallback onJoin;

  final VoidCallback? onAboutWider, onPrivacy, onTerms;

  const MuqamLandingActions({
    required this.onStartWithSkill,
    required this.onCreateTeam,
    required this.onInviteCode,
    required this.onJoin,
    this.onAboutWider,
    this.onPrivacy,
    this.onTerms,
  });
}

/// The MUQAM landing home screen, in Arabic (right to left) and English,
/// with the web layout on wide screens and the phone layout on narrow ones.
class MuqamLandingPage extends StatefulWidget {
  final MuqamLang lang;
  final ValueChanged<MuqamLang> onLangChanged;
  final MuqamLandingActions actions;

  const MuqamLandingPage({
    required this.lang,
    required this.onLangChanged,
    required this.actions,
    super.key,
  });

  @override
  State<MuqamLandingPage> createState() => _MuqamLandingPageState();
}

class _MuqamLandingPageState extends State<MuqamLandingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );
  final _aboutKey = GlobalKey();
  final _howKey = GlobalKey();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_intro.isAnimating || _intro.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
    } else {
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  void _scrollTo(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = MuqamLandingStrings(widget.lang);
    final a = widget.actions;
    final web = MuqamBreakpoints.isWeb(context);
    final side = web ? 32.0 : 16.0;
    const inner = MuqamBreakpoints.maxContent - 64;

    return Localizations.override(
      context: context,
      locale: widget.lang.locale,
      child: Directionality(
        textDirection: widget.lang.direction,
        child: Material(
          color: MuqamColors.white,
          child: Column(
            children: [
              MuqamLandingTopBar(
                strings: strings,
                web: web,
                onAbout: () => _scrollTo(_aboutKey),
                onHow: () => _scrollTo(_howKey),
                onJoin: a.onJoin,
                onStartWithSkill: a.onStartWithSkill,
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      MuqamLandingHero(
                        strings: strings,
                        intro: _intro,
                        web: web,
                        onStartWithSkill: a.onStartWithSkill,
                        onCreateTeam: a.onCreateTeam,
                        onInviteCode: a.onInviteCode,
                      ),
                      if (!web) const SizedBox(height: 32),
                      ColoredBox(
                        color: MuqamColors.wash,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(side, 32, side, 32),
                          child: MuqamContent(
                            maxWidth: inner,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                KeyedSubtree(
                                  key: _aboutKey,
                                  child: MuqamLandingAbout(
                                    strings: strings,
                                    web: web,
                                  ),
                                ),
                                const SizedBox(height: 40),
                                Column(
                                  key: _howKey,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    MuqamKicker(strings.howKicker),
                                    const SizedBox(height: 12),
                                    MuqamHeading(strings.howHeading),
                                    const SizedBox(height: 32),
                                    MuqamHowItWorks(strings: strings, web: web),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(side, 40, side, 0),
                        child: MuqamLandingTracks(strings: strings, web: web),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          side,
                          web ? 32 : 24,
                          side,
                          0,
                        ),
                        child: MuqamContent(
                          maxWidth: inner,
                          child: MuqamLandingCta(
                            strings: strings,
                            web: web,
                            onCreateTeam: a.onCreateTeam,
                            onStartWithSkill: a.onStartWithSkill,
                          ),
                        ),
                      ),
                      MuqamLandingFooter(
                        strings: strings,
                        web: web,
                        onAboutWider: a.onAboutWider,
                        onPrivacy: a.onPrivacy,
                        onTerms: a.onTerms,
                        onOtherLanguage: () =>
                            widget.onLangChanged(widget.lang.other),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
