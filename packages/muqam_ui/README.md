<!--
SPDX-FileCopyrightText: 2026 Wider Community

SPDX-License-Identifier: AGPL-3.0-or-later
-->

# muqam_ui

MUQAM screens as reusable blocks. The MUQAM app uses them, and the MUQAM Admin Portal (Flutter web) can use the same blocks, so each screen is built once.

## Landing home screen

`MuqamLandingPage` is the page people see before they sign in. It is built from blocks that can also be used on their own:

| Block | What it shows |
|---|---|
| `MuqamLandingTopBar` | The mark and name, About us, How it works, Join, Start with your skill. Phones show the mark and Join. |
| `MuqamLandingHero` | "Your skill completes a team and grows with it.", the seat capsule, Start with your skill, Create a team for your project, Have an invite code? |
| `MuqamSeatCapsule` | Three people in a team and an open seat that fills with you: Saved for you, Welcome, You're in. |
| `MuqamLandingAbout` | About us: MUQAM Community, by Wider, and Together, we make it possible. |
| `MuqamHowItWorks` | Four steps next to an animated scene for each. Play walks through them; tapping a step shows its scene. |
| `MuqamLandingTracks` | Your skill community and Project teams. |
| `MuqamLandingCta` | Have a project missing people on your team? |
| `MuqamLandingFooter` | About Wider, Privacy, Terms, the other language, and the copyright. |
| `MuqamJoinPlaceholder` | Where the buttons lead until the registration screen is built. |

- **Languages:** Arabic (right to left) and English, from `MuqamLandingStrings`. The footer switches language.
- **Sizes:** the web layout from 900 px wide, the phone layout below that.
- **Motion:** with reduced motion turned on, the page shows its final state and nothing moves.
- **Type:** Alexandria (SIL OFL 1.1, `fonts/OFL-Alexandria.txt`), one variable font for every weight.

The page does not navigate by itself: the app passes `MuqamLandingActions`.

```dart
MuqamLandingPage(
  lang: MuqamLang.ar,
  onLangChanged: (lang) => setState(() => this.lang = lang),
  actions: MuqamLandingActions(
    onStartWithSkill: () => context.go('/home/join?from=skill'),
    onCreateTeam: () => context.go('/home/join?from=team'),
    onInviteCode: () => context.go('/home/join?from=invite'),
    onJoin: () => context.go('/home/join?from=join'),
  ),
)
```
