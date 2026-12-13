// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../figures.dart';
import '../tokens.dart';
import 'landing_strings.dart';

/// The hero's capsule: three people sit in a team, an open seat appears,
/// says "Saved for you", welcomes you, and fills with you: "You're in".
///
/// [progress] runs from 0 to 1 (about four seconds); at 1 the capsule rests
/// in its final state, which is what people who turned motion off see.
class MuqamSeatCapsule extends StatelessWidget {
  final Animation<double> progress;
  final MuqamLandingStrings strings;
  final bool compact;

  const MuqamSeatCapsule({
    required this.progress,
    required this.strings,
    this.compact = false,
    super.key,
  });

  static const _total = 4.2; // seconds

  /// The part of [progress] between [from] and [to] seconds, eased.
  double _at(double from, double to, [Curve curve = Curves.easeOutCubic]) {
    final t = ((progress.value * _total - from) / (to - from)).clamp(0.0, 1.0);
    return curve.transform(t);
  }

  @override
  Widget build(BuildContext context) {
    final avatar = compact ? 56.0 : 72.0;
    final width = compact ? 312.0 : 376.0;
    final height = compact ? 92.0 : 108.0;
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) {
        Widget pop(double start, Widget child) {
          final t = _at(start, start + 0.45, Curves.easeOutBack);
          return Opacity(
            opacity: _at(start, start + 0.2),
            child: Transform.scale(scale: 0.4 + 0.6 * t, child: child),
          );
        }

        return Semantics(
          label: strings.seatCaption,
          image: true,
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0x1FFFFFFF),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: const [
                        BoxShadow(color: Color(0x591CC8D4), blurRadius: 32),
                      ],
                    ),
                  ),
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RingPainter(_at(0, 1.4, Curves.easeInOut)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Container(
                    width: width - 12,
                    height: height - 12,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: MuqamColors.lapis900,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      spacing: 12,
                      children: [
                        for (var i = 0; i < 3; i++)
                          pop(
                            0.2 + i * 0.3,
                            MuqamAvatar.character(
                              i == 0 ? 0 : (i == 1 ? 1 : 2),
                              size: avatar,
                              ring: MuqamColors.night,
                            ),
                          ),
                        pop(1.6, _seat(avatar)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _seat(double size) {
    final pulse = math.sin(_at(2.0, 3.1, Curves.linear) * math.pi);
    final fill = _at(3.1, 3.5);
    final saved = _at(2.0, 2.3) * (1 - _at(3.1, 3.35));
    final inside = _at(3.4, 3.7);
    final welcome = _at(2.2, 2.5) * (1 - _at(3.6, 3.9));
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Transform.scale(
            scale: 1 + 0.06 * pulse,
            child: CustomPaint(
              size: Size.square(size),
              painter: _DashedCirclePainter(1 - fill),
              child: SizedBox.square(
                dimension: size,
                child: Center(
                  child: Opacity(
                    opacity: 1 - fill,
                    child: Text(
                      '+',
                      style: MuqamType.style(
                        size * 0.45,
                        weight: 300,
                        color: MuqamColors.turquoise400,
                        height: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Opacity(
            opacity: fill,
            child: Transform.scale(
              scale: 0.4 + 0.6 * Curves.easeOutBack.transform(fill),
              child: MuqamAvatar(
                size: size,
                svg: MuqamFigures.person('#12284F'),
                background: MuqamColors.lapis100,
                ring: MuqamColors.turquoise400,
                ringWidth: 2,
              ),
            ),
          ),
          PositionedDirectional(
            bottom: -12,
            child: Stack(
              alignment: Alignment.center,
              children: [
                _badge(strings.seatSaved, saved, dark: false),
                _badge(strings.seatIn, inside, dark: true),
              ],
            ),
          ),
          PositionedDirectional(
            bottom: size + 14,
            end: -6,
            child: Opacity(
              opacity: welcome,
              child: Transform.translate(
                offset: Offset(0, 6 * (1 - welcome)),
                child: _Bubble(strings.seatWelcome),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String text, double t, {required bool dark}) => Opacity(
    opacity: t,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: dark ? MuqamColors.night : MuqamColors.turquoise400,
        borderRadius: BorderRadius.circular(999),
        border: dark ? Border.all(color: MuqamColors.turquoise400) : null,
        boxShadow: const [
          BoxShadow(
            color: Color(0x590C1222),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        text,
        maxLines: 1,
        style: MuqamType.style(
          12,
          weight: 600,
          height: 1,
          color: dark ? MuqamColors.white : MuqamColors.night,
        ),
      ),
    ),
  );
}

class _Bubble extends StatelessWidget {
  final String text;
  const _Bubble(this.text);

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxWidth: 200),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: const BoxDecoration(
      color: MuqamColors.white,
      borderRadius: BorderRadiusDirectional.only(
        topStart: Radius.circular(14),
        topEnd: Radius.circular(14),
        bottomStart: Radius.circular(14),
        bottomEnd: Radius.circular(4),
      ),
      boxShadow: [
        BoxShadow(
          color: Color(0x4D0C1222),
          blurRadius: 24,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: Text(
      text,
      style: MuqamType.style(13, weight: 500, color: MuqamColors.night),
    ),
  );
}

/// The violet-to-turquoise ring that draws itself around the capsule.
class _RingPainter extends CustomPainter {
  final double t;
  _RingPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final rect = Rect.fromLTWH(3, 3, size.width - 6, size.height - 6);
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.height / 2),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        colors: [MuqamColors.violet600, MuqamColors.turquoise400],
      ).createShader(rect);
    final path = Path()..addRRect(rrect);
    if (t >= 1) {
      canvas.drawPath(path, paint);
      return;
    }
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * t), paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.t != t;
}

/// The open seat: a dashed turquoise circle.
class _DashedCirclePainter extends CustomPainter {
  final double opacity;
  _DashedCirclePainter(this.opacity);

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = MuqamColors.turquoise400.withValues(alpha: opacity);
    final r = size.width / 2 - 1;
    const dashes = 24;
    const sweep = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: size.center(Offset.zero), radius: r),
        i * sweep,
        sweep * 0.55,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter old) => old.opacity != opacity;
}
