// SPDX-FileCopyrightText: 2026 Wider Community
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// The MUQAM mark of the landing design: two bars, a stepped line that
/// rises to the middle, and the point above it.
class MuqamLogo extends StatelessWidget {
  final double height;
  final Color color;
  final Color spark;

  const MuqamLogo({
    this.height = 16,
    this.color = MuqamColors.white,
    this.spark = MuqamColors.turquoise400,
    super.key,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: height * _LogoPainter.w / _LogoPainter.h,
    child: CustomPaint(painter: _LogoPainter(color, spark)),
  );
}

class _LogoPainter extends CustomPainter {
  static const w = 432.0, h = 167.0;
  final Color color, spark;
  _LogoPainter(this.color, this.spark);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / w, size.height / h);
    canvas.translate(6, 6);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(8, 8)
      ..lineTo(8, 147)
      ..moveTo(412, 8)
      ..lineTo(412, 147)
      ..moveTo(44, 118)
      ..lineTo(124, 118)
      ..lineTo(124, 94)
      ..lineTo(168, 94)
      ..lineTo(168, 70)
      ..lineTo(252, 70)
      ..lineTo(252, 94)
      ..lineTo(296, 94)
      ..lineTo(296, 118)
      ..lineTo(376, 118);
    canvas.drawPath(path, stroke);
    canvas.drawCircle(const Offset(210, 36), 16, Paint()..color = spark);
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.color != color || old.spark != spark;
}
