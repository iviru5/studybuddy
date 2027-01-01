import 'dart:math';

import 'package:flutter/widgets.dart';

import '../data/phrases.dart';
import 'theme.dart';

/// Small ink drawings that match the room.
enum Doodle { drop, list, gear, energetic, calm, tired, stressed }

Doodle doodleFor(Mood m) => switch (m) {
  Mood.energetic => Doodle.energetic,
  Mood.calm => Doodle.calm,
  Mood.tired => Doodle.tired,
  Mood.stressed => Doodle.stressed,
};

class DoodleIcon extends StatelessWidget {
  const DoodleIcon(this.doodle, {super.key, this.size = 24});
  final Doodle doodle;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _DoodlePainter(doodle));
}

class _DoodlePainter extends CustomPainter {
  _DoodlePainter(this.doodle);
  final Doodle doodle;

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 24);
    final pen = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width > 40 ? 1.3 : 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dot = Paint()..color = ink;
    void path(List<double> m, List<List<double>> curves) {
      final p = Path()..moveTo(m[0], m[1]);
      for (final q in curves) {
        q.length == 2 ? p.lineTo(q[0], q[1]) : p.quadraticBezierTo(q[0], q[1], q[2], q[3]);
      }
      c.drawPath(p, pen);
    }

    void face() => c.drawCircle(const Offset(12, 13), 8.5, pen);
    switch (doodle) {
      case Doodle.drop:
        final p = Path()
          ..moveTo(12, 3)
          ..cubicTo(7, 10, 5, 12, 5, 15.5)
          ..cubicTo(5, 23, 19, 23, 19, 15.5)
          ..cubicTo(19, 12, 17, 10, 12, 3);
        c
          ..drawPath(p, Paint()..color = accentSoft)
          ..drawPath(p, pen);
        path(
          [8.5, 15.5],
          [
            [8.7, 18.3, 11.2, 18.6],
          ],
        );
      case Doodle.list:
        for (final y in [6.0, 12.0, 18.0]) {
          c.drawLine(Offset(10, y), Offset(20, y), pen);
        }
        path(
          [3.5, 6],
          [
            [5, 7.6],
            [7.5, 4],
          ],
        );
        path(
          [3.5, 12],
          [
            [5, 13.6],
            [7.5, 10],
          ],
        );
        c.drawCircle(const Offset(5.4, 18), 1.7, pen);
      case Doodle.gear:
        for (final (y, x) in [(6.0, 15.0), (12.0, 8.0), (18.0, 14.0)]) {
          c
            ..drawLine(Offset(3.5, y), Offset(x - 2.4, y), pen)
            ..drawLine(Offset(x + 2.4, y), Offset(20.5, y), pen)
            ..drawCircle(Offset(x, y), 2.4, pen);
        }
      case Doodle.energetic:
        c.drawCircle(const Offset(12, 12), 6, pen);
        for (var i = 0; i < 8; i++) {
          final d = Offset.fromDirection(i * pi / 4);
          c.drawLine(const Offset(12, 12) + d * 8.6, const Offset(12, 12) + d * 11, pen);
        }
        c
          ..drawCircle(const Offset(10, 11), .8, dot)
          ..drawCircle(const Offset(14, 11), .8, dot);
        path(
          [9.3, 13.4],
          [
            [12, 16.6, 14.7, 13.4],
          ],
        );
      case Doodle.calm:
        face();
        path(
          [7.6, 12],
          [
            [9, 10.6, 10.4, 12],
          ],
        );
        path(
          [13.6, 12],
          [
            [15, 10.6, 16.4, 12],
          ],
        );
        path(
          [9.4, 16],
          [
            [12, 18, 14.6, 16],
          ],
        );
      case Doodle.tired:
        face();
        path(
          [7.6, 12.4],
          [
            [9, 13.8, 10.4, 12.4],
          ],
        );
        path(
          [13.6, 12.4],
          [
            [15, 13.8, 16.4, 12.4],
          ],
        );
        c.drawOval(Rect.fromCenter(center: const Offset(12, 17.3), width: 2.6, height: 2.2), pen);
        path(
          [18, 1.5],
          [
            [22, 1.5],
            [18, 5.5],
            [22, 5.5],
          ],
        );
      case Doodle.stressed:
        face();
        path(
          [7.4, 10.6],
          [
            [10.2, 9.4],
          ],
        );
        path(
          [16.6, 10.6],
          [
            [13.8, 9.4],
          ],
        );
        c
          ..drawCircle(const Offset(9.2, 13), .9, dot)
          ..drawCircle(const Offset(14.8, 13), .9, dot);
        path(
          [8.6, 17.4],
          [
            [9.8, 16, 11, 17.2],
            [12.2, 18.4, 13.4, 17.2],
            [14.4, 16.2, 15.4, 17.2],
          ],
        );
        path(
          [12, 2.6],
          [
            [9, .8, 9.6, 3.2],
            [10.2, 5, 12.8, 3.6],
            [15.4, 1.6, 13.4, .8],
          ],
        );
    }
  }

  @override
  bool shouldRepaint(_DoodlePainter old) => old.doodle != doodle;
}
