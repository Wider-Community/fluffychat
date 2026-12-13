// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

import '../muqam_logo.dart';
import '../tokens.dart';
import 'hero_section.dart';
import 'landing_strings.dart';
import 'landing_widgets.dart';

/// Where the landing page's buttons lead until the registration screen is
/// built: says what comes next, and offers sign in for people who already
/// have an account.
class MuqamJoinPlaceholder extends StatelessWidget {
  final MuqamLang lang;
  final VoidCallback onBack;
  final VoidCallback? onSignIn;

  const MuqamJoinPlaceholder({
    required this.lang,
    required this.onBack,
    this.onSignIn,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final s = MuqamLandingStrings(lang);
    return Directionality(
      textDirection: lang.direction,
      child: Material(
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: MuqamLandingHero.gradient),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: MuqamColors.white,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(
                          child: MuqamLogo(
                            height: 28,
                            color: MuqamColors.lapis900,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Semantics(
                          header: true,
                          child: Text(
                            s.joinTitle,
                            textAlign: TextAlign.center,
                            style: MuqamType.style(
                              20,
                              weight: 600,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          s.joinSoon,
                          textAlign: TextAlign.center,
                          style: MuqamType.style(14, color: MuqamColors.muted),
                        ),
                        const SizedBox(height: 28),
                        MuqamButton(
                          label: s.joinBack,
                          onPressed: onBack,
                          expand: true,
                        ),
                        if (onSignIn != null) ...[
                          const SizedBox(height: 16),
                          Center(
                            child: MuqamLink(
                              label: s.joinHaveAccount,
                              onTap: onSignIn,
                              color: MuqamColors.royal600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
