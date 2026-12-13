// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../figures.dart';
import '../tokens.dart';
import 'landing_strings.dart';

/// "How it works": four numbered steps next to a small animated scene for
/// each. The scene waits until someone presses Play, then walks through
/// the steps; tapping a step shows its scene.
class MuqamHowItWorks extends StatefulWidget {
  final MuqamLandingStrings strings;
  final bool web;

  const MuqamHowItWorks({required this.strings, required this.web, super.key});

  @override
  State<MuqamHowItWorks> createState() => _MuqamHowItWorksState();
}

class _MuqamHowItWorksState extends State<MuqamHowItWorks>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scene = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
    value: 1,
  )..addStatusListener(_next);
  int _step = 0;
  bool _playing = false;

  void _next(AnimationStatus status) {
    if (status != AnimationStatus.completed || !_playing) return;
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted || !_playing) return;
      setState(() => _step = (_step + 1) % 4);
      _run();
    });
  }

  void _run() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _scene.value = 1;
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted && _playing) _next(AnimationStatus.completed);
      });
      return;
    }
    _scene.forward(from: 0);
  }

  void _toggle() {
    setState(() => _playing = !_playing);
    if (_playing) {
      _run();
    } else {
      _scene.value = 1;
    }
  }

  void _select(int i) {
    setState(() {
      _step = i;
      _playing = false;
    });
    _scene.value = 1;
  }

  @override
  void dispose() {
    _scene.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final steps = _Steps(
      strings: s,
      current: _step,
      onSelect: _select,
      fill: widget.web,
    );
    final scene = _ScenePanel(
      strings: s,
      step: _step,
      progress: _scene,
      playing: _playing,
      onToggle: _toggle,
      compact: !widget.web,
    );
    if (!widget.web) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 340, child: scene),
          const SizedBox(height: 20),
          steps,
        ],
      );
    }
    return SizedBox(
      height: 460,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 556, child: steps),
          const SizedBox(width: 48),
          Expanded(flex: 612, child: scene),
        ],
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  final MuqamLandingStrings strings;
  final int current;
  final ValueChanged<int> onSelect;
  final bool fill;

  const _Steps({
    required this.strings,
    required this.current,
    required this.onSelect,
    required this.fill,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      for (var i = 0; i < 4; i++)
        _StepItem(
          n: i + 1,
          text: strings.steps[i],
          active: i == current,
          onTap: () => onSelect(i),
        ),
    ];
    return Stack(
      children: [
        PositionedDirectional(
          start: 8 + 21,
          top: 30,
          bottom: 30,
          width: 2,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [MuqamColors.royal600, MuqamColors.turquoise500],
              ),
            ),
          ),
        ),
        Column(
          mainAxisAlignment: fill
              ? MainAxisAlignment.spaceBetween
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: fill ? 0 : 16,
          children: items,
        ),
      ],
    );
  }
}

class _StepItem extends StatelessWidget {
  final int n;
  final MuqamStepText text;
  final bool active;
  final VoidCallback onTap;

  const _StepItem({
    required this.n,
    required this.text,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    selected: active,
    button: true,
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: active ? const Color(0x2E2447E6) : const Color(0x002447E6),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active ? MuqamColors.royal600 : MuqamColors.white,
                  border: Border.all(color: MuqamColors.royal600, width: 2),
                ),
                child: Text(
                  '$n',
                  style: MuqamType.style(
                    13,
                    weight: 600,
                    height: 1,
                    color: active ? MuqamColors.white : MuqamColors.royal600,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      text.title,
                      style: MuqamType.style(15, weight: 600, height: 1.4),
                    ),
                    Text(
                      text.body,
                      style: MuqamType.style(13, color: MuqamColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ScenePanel extends StatelessWidget {
  final MuqamLandingStrings strings;
  final int step;
  final Animation<double> progress;
  final bool playing, compact;
  final VoidCallback onToggle;

  const _ScenePanel({
    required this.strings,
    required this.step,
    required this.progress,
    required this.playing,
    required this.onToggle,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    label: strings.sceneLabel,
    container: true,
    child: Container(
      decoration: BoxDecoration(
        color: MuqamColors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      padding: const EdgeInsets.all(16),
      child: Stack(
        children: [
          Positioned.fill(
            bottom: 44,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: AnimatedBuilder(
                    key: ValueKey(step),
                    animation: progress,
                    builder: (context, _) => _SceneCard(
                      strings: strings,
                      step: step,
                      t: progress.value,
                    ),
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            end: 0,
            bottom: 0,
            child: _PlayButton(
              label: playing ? strings.pause : strings.play,
              onTap: onToggle,
            ),
          ),
        ],
      ),
    ),
  );
}

class _PlayButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PlayButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: MuqamColors.white,
    shape: const StadiumBorder(side: BorderSide(color: MuqamColors.ink)),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        child: Text(label, style: MuqamType.style(13, weight: 500, height: 1)),
      ),
    ),
  );
}

/// The scene of one step at time [t] (0..1).
class _SceneCard extends StatelessWidget {
  final MuqamLandingStrings strings;
  final int step;
  final double t;

  const _SceneCard({
    required this.strings,
    required this.step,
    required this.t,
  });

  /// How far [t] is between [a] and [b], eased.
  double _in(double a, double b) =>
      Curves.easeOutCubic.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  Widget _appear(double a, Widget child) {
    final v = _in(a, a + 0.15);
    return Opacity(
      opacity: v,
      child: Transform.translate(offset: Offset(0, 8 * (1 - v)), child: child),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
    width: 320,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: MuqamColors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1F12284F),
          blurRadius: 32,
          offset: Offset(0, 12),
        ),
      ],
    ),
    child: switch (step) {
      0 => _account(),
      1 => _seat(),
      2 => _team(),
      _ => _room(),
    },
  );

  Widget _chip(String text, {Color? color, Color? border}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: color ?? MuqamColors.lapis50,
      borderRadius: BorderRadius.circular(999),
      border: border == null ? null : Border.all(color: border),
    ),
    child: Text(text, style: MuqamType.style(12, weight: 500, height: 1.3)),
  );

  Widget _account() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        children: [
          MuqamAvatar.person(0, size: 44),
          const SizedBox(width: 12),
          Container(
            width: 140 * _in(0, 0.3),
            height: 10,
            decoration: BoxDecoration(
              color: MuqamColors.lapis100,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _appear(0.3, _chip(strings.chipDesign)),
          _appear(0.45, _chip(strings.chipResearch)),
        ],
      ),
      const SizedBox(height: 16),
      _appear(
        0.7,
        Text(
          strings.emailVerified,
          style: MuqamType.style(13, weight: 600, color: MuqamColors.green600),
        ),
      ),
    ],
  );

  Widget _seat() {
    final arrive = _in(0.45, 0.75);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 10,
          children: [
            MuqamAvatar.person(1, size: 48),
            MuqamAvatar.person(2, size: 48),
            SizedBox(
              width: 104,
              height: 48,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Opacity(
                    opacity: 1 - arrive,
                    child: Container(
                      height: 40,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: MuqamColors.turquoise500,
                          width: 1.5,
                        ),
                        color: MuqamColors.turquoise100,
                      ),
                      child: Text(
                        strings.openSeat,
                        style: MuqamType.style(
                          12,
                          weight: 600,
                          height: 1,
                          color: MuqamColors.lapis900,
                        ),
                      ),
                    ),
                  ),
                  Opacity(
                    opacity: arrive,
                    child: Transform.translate(
                      offset: Offset(0, -40 * (1 - arrive)),
                      child: MuqamAvatar.person(0, size: 48),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          '${strings.teamName} · ${strings.seatsOf(arrive >= 1 ? 3 : 2)}',
          style: MuqamType.style(12, color: MuqamColors.muted),
        ),
      ],
    );
  }

  Widget _team() {
    final ways = [
      (_iconRequest, strings.wayRequest, strings.wayRequestBody),
      (_iconInvite, strings.wayInvite, strings.wayInviteBody),
      (_iconRecommend, strings.wayRecommend, strings.wayRecommendBody),
    ];
    final done = [
      for (var i = 0; i < 3; i++) _in(0.15 + i * 0.2, 0.3 + i * 0.2),
    ];
    final filled = 2 + done.where((d) => d >= 1).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                strings.teamName,
                style: MuqamType.style(14, weight: 600, height: 1.3),
              ),
            ),
            Text(
              strings.seatsOf(filled),
              style: MuqamType.style(12, color: MuqamColors.muted, height: 1.3),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: SizedBox(
            height: 6,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: MuqamColors.lapis50),
                ),
                FractionallySizedBox(
                  widthFactor: (2 + done.fold(0.0, (a, b) => a + b)) / 5,
                  child: const ColoredBox(color: MuqamColors.turquoise500),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: MuqamColors.lapis50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.all(6),
                  child: SvgPicture.string(ways[i].$1),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ways[i].$2,
                        style: MuqamType.style(12, weight: 600, height: 1.3),
                      ),
                      Text(
                        ways[i].$3,
                        style: MuqamType.style(
                          11,
                          color: MuqamColors.muted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                Opacity(
                  opacity: done[i],
                  child: Text(
                    '✓',
                    style: MuqamType.style(
                      14,
                      weight: 700,
                      color: MuqamColors.green600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        _appear(
          0.85,
          Text(
            strings.teamCompleted,
            textAlign: TextAlign.center,
            style: MuqamType.style(
              13,
              weight: 600,
              color: MuqamColors.green600,
            ),
          ),
        ),
      ],
    );
  }

  static const _icon =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#2447E6" stroke-width="2" '
      'stroke-linecap="round" stroke-linejoin="round">';
  static const _iconRequest =
      '$_icon<path d="M10 17l5-5-5-5M15 12H3M15 4h4a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-4"/></svg>';
  static const _iconInvite =
      '$_icon<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M3 7l9 6 9-6"/></svg>';
  static const _iconRecommend =
      '$_icon<path d="M12 3l2.6 5.6 6.1.7-4.5 4.2 1.2 6L12 16.6l-5.4 2.9 1.2-6-4.5-4.2 6.1-.7z"/></svg>';

  Widget _room() {
    Widget bubble(int tone, String text, {required bool mine}) => Row(
      mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 8,
      children: [
        if (!mine) MuqamAvatar.person(tone, size: 28),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: mine ? MuqamColors.royal600 : MuqamColors.lapis50,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              text,
              style: MuqamType.style(
                12,
                height: 1.4,
                color: mine ? MuqamColors.white : MuqamColors.ink,
              ),
            ),
          ),
        ),
        if (mine) MuqamAvatar.person(tone, size: 28),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          strings.generalRoom,
          style: MuqamType.style(14, weight: 600, height: 1.3),
        ),
        const SizedBox(height: 12),
        _appear(0.1, bubble(0, strings.chatAttached, mine: false)),
        const SizedBox(height: 8),
        _appear(
          0.35,
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 36),
              child: _chip(
                strings.chatFile,
                color: MuqamColors.white,
                border: MuqamColors.lapis100,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _appear(0.6, bubble(1, strings.chatReply, mine: true)),
      ],
    );
  }
}
