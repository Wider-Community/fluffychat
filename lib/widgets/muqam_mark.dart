// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

/// MUQAM brand colours (MUQAM brand guide).
abstract class MuqamBrand {
  static const lapis = Color(0xFF6AA2F2);
  static const deepLapis = Color(0xFF1E4A8E);
  static const nightLapis = Color(0xFF0D1830);
  static const voidColor = Color(0xFF07050F);
  static const mist = Color(0xFFC7CDD8);
  static const muted = Color(0xFF9AA1AE);
  static const rule = Color(0xFF3A3550);
}

/// MUQAM: The Meeting, drawn exactly as in the brand guide (two bars, four
/// straight lines meeting at one point, no middle line), with an opening
/// animation:
///
/// "MUQAM brings four lines in from Wider's two bars and lets them meet at
/// one point: many people, from many places, arriving at one place they
/// share."
///
/// 1. Wider's two bars slide in from the sides.
/// 2. Four lines set out from the bars, each at its own moment (many
///    people, from many places), and travel in towards the centre.
/// 3. They all arrive together, and the point appears where they meet,
///    with one soft ring as they arrive. Then the mark rests.
///
/// [progress] runs from 0 to 1; at 1 the mark is the still logo.
class MuqamAnimatedMark extends StatelessWidget {
  final Animation<double> progress;
  final double height;
  final Color color;

  const MuqamAnimatedMark({
    required this.progress,
    this.height = 96,
    this.color = MuqamBrand.lapis,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'MUQAM',
    image: true,
    child: SizedBox(
      height: height,
      width: height * _MarkPainter.viewWidth / _MarkPainter.viewHeight,
      child: CustomPaint(painter: _MarkPainter(progress, color)),
    ),
  );
}

class _MarkPainter extends CustomPainter {
  final Animation<double> progress;
  final Color color;

  _MarkPainter(this.progress, this.color) : super(repaint: progress);

  // The guide's viewBox: -6 -6 432 167, stroke 12, round caps.
  static const viewLeft = -6.0, viewTop = -6.0;
  static const viewWidth = 432.0, viewHeight = 167.0;
  static const stroke = 12.0;
  static const centre = Offset(210, 77.5);

  // Where each part of the opening plays, as a share of the whole.
  static const _bars = Interval(0, 0.3, curve: Curves.easeOutCubic);
  // Each line leaves its bar at its own moment; all arrive at 0.78.
  static const _lines = [
    (Offset(376, 37.5), Interval(0.26, 0.78, curve: Curves.easeInOutCubic)),
    (Offset(44, 117.5), Interval(0.32, 0.78, curve: Curves.easeInOutCubic)),
    (Offset(44, 37.5), Interval(0.38, 0.78, curve: Curves.easeInOutCubic)),
    (Offset(376, 117.5), Interval(0.44, 0.78, curve: Curves.easeInOutCubic)),
  ];
  static const _point = Interval(0.76, 0.9, curve: Curves.easeOutBack);
  static const _ring = Interval(0.78, 1, curve: Curves.easeOutCubic);

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    final scale = size.height / viewHeight;
    canvas.scale(scale);
    canvas.translate(-viewLeft, -viewTop);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    // 1. The bars slide in from outside, and fade in as they come.
    final bars = _bars.transform(t);
    if (bars > 0) {
      final shift = (1 - bars) * 90;
      final barPaint = Paint()
        ..color = color.withValues(alpha: color.a * bars)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(8 - shift, 8), Offset(8 - shift, 147), barPaint);
      canvas.drawLine(
        Offset(412 + shift, 8),
        Offset(412 + shift, 147),
        barPaint,
      );
    }

    // 2. The lines travel in from the bars towards the centre.
    for (final (start, interval) in _lines) {
      final share = interval.transform(t);
      if (share <= 0) continue;
      canvas.drawLine(start, Offset.lerp(start, centre, share)!, paint);
    }

    // 3. Where they meet: one soft ring goes out once, then the point.
    final ring = _ring.transform(t);
    if (ring > 0 && ring < 1) {
      canvas.drawCircle(
        centre,
        18 + ring * 46,
        Paint()
          ..color = color.withValues(alpha: color.a * 0.45 * (1 - ring))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
    // The point: a circle of r 12 stroked 12 wide, so a solid r 18 dot.
    final point = _point.transform(t);
    if (point > 0) {
      canvas.drawCircle(
        centre,
        18 * point,
        Paint()
          ..color = color
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.progress != progress || old.color != color;
}

/// MUQAM: the bilingual wordmark from the brand guide: MUQAM in Montserrat
/// Medium, tracked +140, a hairline, then مُقام in Tajawal Bold.
class MuqamWordmark extends StatelessWidget {
  final double size;
  final Color color;

  const MuqamWordmark({this.size = 34, this.color = Colors.white, super.key});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: .min,
    textDirection: TextDirection.ltr,
    crossAxisAlignment: .center,
    spacing: size * 0.6,
    children: [
      Text(
        'MUQAM',
        style: TextStyle(
          fontFamily: 'Montserrat',
          fontWeight: FontWeight.w500,
          fontSize: size,
          height: 1,
          letterSpacing: size * 0.14,
          color: color,
        ),
      ),
      Container(width: 1, height: size * 1.1, color: MuqamBrand.rule),
      Text(
        'مُقام',
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w700,
          fontSize: size * 1.12,
          height: 1.2,
          color: color,
        ),
      ),
    ],
  );
}

/// MUQAM: a soft Lapis glow over Void, as on the brand guide's hero.
class MuqamVoidBackground extends StatelessWidget {
  final Widget child;

  const MuqamVoidBackground({required this.child, super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: MuqamBrand.voidColor,
      gradient: RadialGradient(
        center: const Alignment(0, -0.55),
        radius: 1.1,
        colors: [
          Color.lerp(MuqamBrand.voidColor, MuqamBrand.lapis, 0.16)!,
          MuqamBrand.voidColor,
        ],
        stops: const [0, 0.6],
      ),
    ),
    child: child,
  );
}
