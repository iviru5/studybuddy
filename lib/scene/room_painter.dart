import 'dart:math';

import 'package:flutter/widgets.dart';

import '../ui/theme.dart';
import 'pose.dart';

/// Draws the study room in ink. Everything is placed on a [size] canvas and
/// scaled to fit. [room] holds the ids of the shop items that are out.
class RoomPainter extends CustomPainter {
  RoomPainter({required this.room, required this.pose, this.time = 0, this.view, this.ghostOnly = false});

  static const size = Size(360, 430);

  final Set<String> room;

  /// Read while painting, so that an animation only has to repaint.
  final Pose Function() pose;
  final double time;

  /// The part to show, for shop pictures. Null shows the whole room.
  final Rect? view;

  /// Just the companion, for the app icon.
  final bool ghostOnly;

  double get _t => time;

  late Canvas _c;
  static const _floor = 318.0;
  static const _shade = Color(0xFFE4E2DD);
  static const _light = floor;
  static const _mid = Color(0xFFBDBAB4);

  bool _has(String id) => room.contains(id);

  @override
  void paint(Canvas canvas, Size size) {
    final v = view ?? (Offset.zero & RoomPainter.size);
    final k = min(size.width / v.width, size.height / v.height);
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate((size.width - v.width * k) / 2, (size.height - v.height * k) / 2)
      ..scale(k)
      ..translate(-v.left, -v.top);
    _c = canvas;
    final p = pose();
    if (ghostOnly) {
      _ghost(p, hem: 292);
      canvas.restore();
      return;
    }
    _floorAndWall();
    _window();
    _bed();
    _shelves();
    if (_has('plant')) _plant();
    if (_has('fairy_lights')) _lights();
    if (_has('rug')) _rug();
    _shadow(p);
    _ghost(p);
    _desk();
    _deskThings();
    _book(p);
    _pen(p);
    _cup(Offset.lerp(const Offset(262, 274), const Offset(184, 211), p.cup)!, held: p.cup > .05);
    canvas.restore();
  }

  // Pens and brushes
  Paint _ink([double w = 2]) => Paint()
    ..color = ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  Paint _fill(Color c) => Paint()..color = c;
  void _shape(Path p, [Color fill = paper, double w = 2]) => _c
    ..drawPath(p, _fill(fill))
    ..drawPath(p, _ink(w));
  void _box(double l, double t, double w, double h, {double r = 2, Color fill = paper, double line = 2}) =>
      _shape(Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(l, t, w, h), Radius.circular(r))), fill, line);
  void _line(double x1, double y1, double x2, double y2, [double w = 2]) =>
      _c.drawLine(Offset(x1, y1), Offset(x2, y2), _ink(w));

  void _floorAndWall() {
    _c.drawRect(const Rect.fromLTRB(-400, _floor, 760, 900), _fill(_light));
    _line(-400, _floor, 760, _floor, 1.6);
    for (final x in [30.0, 330.0]) {
      _line(x, 344, x + 26, 344, 1);
    }
    _line(312, 412, 350, 412, 1);
    _line(6, 400, 30, 400, 1);
  }

  // The window and what is outside it
  void _window() {
    final loft = _has('layout_loft');
    final w = loft ? const Rect.fromLTWH(18, 116, 92, 94) : const Rect.fromLTWH(22, 44, 104, 122);
    final night = _has('view_stars');
    _c
      ..save()
      ..clipRect(w)
      ..drawRect(
        w,
        _fill(
          night
              ? const Color(0xFF34343A)
              : _has('view_rain')
              ? _shade
              : const Color(0xFFFFFFFF),
        ),
      );
    if (night) {
      final r = Random(4);
      for (var i = 0; i < 26; i++) {
        final glow = .55 + .45 * sin(_t * (1 + r.nextDouble()) + i);
        _c.drawCircle(
          w.topLeft + Offset(r.nextDouble() * w.width, r.nextDouble() * w.height * .8),
          .7 + r.nextDouble(),
          _fill(paper.withValues(alpha: glow)),
        );
      }
      final moon = w.topRight + const Offset(-26, 24);
      _c
        ..drawCircle(moon, 11, _fill(paper))
        ..drawCircle(moon + const Offset(5, -3), 10, _fill(const Color(0xFF34343A)));
    } else if (_has('view_morning')) {
      final sun = w.bottomLeft + const Offset(34, -38);
      for (var i = 0; i < 14; i++) {
        final a = i * pi / 7 + _t * .04;
        _c.drawLine(sun + Offset.fromDirection(a, 20), sun + Offset.fromDirection(a, i.isEven ? 30 : 26), _ink(1.3));
      }
      _c
        ..drawCircle(sun, 14, _fill(paper))
        ..drawCircle(sun, 14, _ink(1.6));
      _cloud(w.topRight + const Offset(-30, 26), .7);
    } else {
      final drift = 5 * sin(_t * .12);
      _cloud(w.topLeft + Offset(34 + drift, 30), 1);
      _cloud(w.topRight + Offset(-22 - drift, 58), .75);
    }
    final hills = Path()
      ..moveTo(w.left - 2, w.bottom - 16)
      ..quadraticBezierTo(w.left + 30, w.bottom - 36, w.left + 58, w.bottom - 16)
      ..quadraticBezierTo(w.left + 84, w.bottom - 34, w.right + 4, w.bottom - 20)
      ..lineTo(w.right + 4, w.bottom + 4)
      ..lineTo(w.left - 4, w.bottom + 4);
    _c.drawPath(hills, _fill(night ? const Color(0xFF232327) : _mid.withValues(alpha: .6)));
    if (_has('view_rain')) {
      final r = Random(9);
      for (var i = 0; i < 34; i++) {
        final x = r.nextDouble() * (w.width + 20), speed = 70 + 60 * r.nextDouble();
        final y = (r.nextDouble() * w.height + _t * speed) % (w.height + 16) - 10;
        final at = w.topLeft + Offset(x - y * .12, y);
        _c.drawLine(at, at + const Offset(-1.4, 10), _ink(.9)..color = const Color(0xFF77746F));
      }
    }
    _c.restore();
    _c.drawRect(w, _ink(2.4));
    _line(w.center.dx, w.top, w.center.dx, w.bottom, 2);
    _line(w.left, w.center.dy, w.right, w.center.dy, 2);
    _box(w.left - 6, w.bottom, w.width + 12, 7);
    // Curtains
    for (final side in [-1.0, 1.0]) {
      final x = side < 0 ? w.left - 7 : w.right + 7;
      final c = Path()
        ..moveTo(x, w.top - 8)
        ..lineTo(x - side * 24, w.top - 8)
        ..quadraticBezierTo(x - side * 20, w.top + 40, x - side * 5, w.top + 62)
        ..quadraticBezierTo(x - side * 12, w.bottom - 20, x - side * 13, w.bottom + 2)
        ..lineTo(x, w.bottom + 2)
        ..close();
      _shape(c, paper, 1.7);
      _c.drawPath(
        Path()
          ..moveTo(x - side * 12, w.top - 6)
          ..quadraticBezierTo(x - side * 10, w.top + 34, x - side * 2, w.top + 58),
        _ink(1),
      );
    }
    _line(w.left - 14, w.top - 9, w.right + 14, w.top - 9, 2.6);
  }

  void _cloud(Offset o, double s) => _shape(
    Path()
      ..moveTo(o.dx - 20 * s, o.dy + 8 * s)
      ..quadraticBezierTo(o.dx - 30 * s, o.dy - 4 * s, o.dx - 14 * s, o.dy - 5 * s)
      ..quadraticBezierTo(o.dx - 6 * s, o.dy - 18 * s, o.dx + 6 * s, o.dy - 8 * s)
      ..quadraticBezierTo(o.dx + 22 * s, o.dy - 10 * s, o.dx + 20 * s, o.dy + 8 * s)
      ..close(),
    const Color(0xFFFFFFFF),
    1.4,
  );

  void _bed() {
    final loft = _has('layout_loft');
    final y = loft ? 64.0 : 214.0;
    if (loft) {
      _box(0, y + 22, 7, _floor - y - 22);
      _box(124, y + 22, 7, _floor - y - 22);
      for (var r = 0; r < 6; r++) {
        _line(104, 120.0 + r * 34, 126, 120.0 + r * 34, 2);
      }
      _line(104, y + 22, 104, _floor, 2);
    } else {
      _box(-6, y - 34, 11, _floor - y + 30, r: 4);
      _box(-2, y + 24, 134, 40, fill: _shade);
    }
    // Pillow, mattress and blanket
    _box(6, y - 16, 44, 20, r: 9);
    _c.drawPath(
      Path()
        ..moveTo(14, y - 6)
        ..quadraticBezierTo(22, y - 3, 30, y - 8),
      _ink(1),
    );
    _box(0, y, 131, loft ? 22 : 26, r: 5);
    _shape(
      Path()
        ..moveTo(56, y - 5)
        ..quadraticBezierTo(94, y - 11, 133, y - 4)
        ..lineTo(134, y + 19)
        ..quadraticBezierTo(96, y + 24, 54, y + 18)
        ..close(),
      _light,
      1.8,
    );
    for (var i = 0; i < 4; i++) {
      _line(72.0 + i * 16, y + 1, 70.0 + i * 16, y + 13, 1);
    }
    if (loft) {
      _box(-4, y + 20, 138, 7);
      _line(-4, y - 22, 134, y - 22, 2);
      for (final x in [30.0, 80.0, 131.0]) {
        _line(x, y - 22, x, y + 20, 1.6);
      }
    }
    if (_has('cat')) _cat(Offset(90, y - 7));
  }

  void _cat(Offset o) {
    final breath = 1 + .03 * sin(_t * 1.8);
    _c
      ..save()
      ..translate(o.dx, o.dy)
      ..scale(1, breath);
    const fur = Color(0xFF6B6863);
    _shape(
      Path()
        ..moveTo(-26, 2)
        ..quadraticBezierTo(-26, -20, 2, -20)
        ..quadraticBezierTo(29, -19, 28, 2)
        ..close(),
      fur,
    );
    _shape(
      Path()
        ..moveTo(-28, 1)
        ..quadraticBezierTo(-31, -12, -25, -20)
        ..lineTo(-18, -14)
        ..lineTo(-11, -14)
        ..lineTo(-4, -19)
        ..quadraticBezierTo(0, -10, -4, 1)
        ..quadraticBezierTo(-16, 5, -28, 1)
        ..close(),
      fur,
    );
    final pale = _ink(1.3)..color = paper;
    for (final x in [-21.0, -10.0]) {
      _c.drawArc(Rect.fromCenter(center: Offset(x, -7), width: 6, height: 4), 0, pi, false, pale);
    }
    _c.drawLine(const Offset(-15.5, -4), const Offset(-15.5, -2.5), pale);
    _c.drawPath(
      Path()
        ..moveTo(27, 0)
        ..quadraticBezierTo(14, 7, 2, 1),
      _ink(5)..color = ink,
    );
    _c.drawPath(
      Path()
        ..moveTo(27, 0)
        ..quadraticBezierTo(14, 7, 2, 1),
      _ink(2.4)..color = fur,
    );
    _c.restore();
  }

  void _shelves() {
    if (_has('bookshelf')) {
      _box(252, 62, 104, _floor - 62);
      for (var s = 0; s < 4; s++) {
        final y = 120.0 + s * 62;
        _booksOn(258, y, 92, s + 3);
        if (y < _floor) _line(252, y, 356, y, 2.4);
      }
    } else {
      _booksOn(268, 128, 50, 2);
      _c.drawCircle(const Offset(330, 118), 9.5, _fill(paper));
      _c.drawCircle(const Offset(330, 118), 9.5, _ink(1.8));
      _line(330, 118, 330, 112, 1.5);
      _line(330, 118, 334, 120, 1.5);
      _box(258, 128, 92, 6);
      _line(272, 134, 272, 142);
      _line(336, 134, 336, 142);
    }
    if (!_has('bookshelf')) {
      // A postcard and a note pinned under the shelf
      _box(282, 156, 30, 22, line: 1.5);
      _c.drawPath(
        Path()
          ..moveTo(286, 174)
          ..lineTo(294, 164)
          ..lineTo(300, 171)
          ..lineTo(304, 167)
          ..lineTo(309, 174),
        _ink(1.1),
      );
      _box(320, 162, 18, 20, fill: accentSoft, line: 1.4);
    }
  }

  void _booksOn(double x, double floor, double width, int seed) {
    final r = Random(seed);
    final end = x + width;
    while (x < end - 8) {
      final w = 7 + r.nextDouble() * 7, h = 26 + r.nextDouble() * 18;
      if (r.nextInt(7) == 0 && x < end - 24) {
        // A little jar between the books
        _box(x + 2, floor - 15, 16, 15, r: 4, line: 1.5);
        _line(x + 2, floor - 10, x + 18, floor - 10, 1);
        x += 22;
        continue;
      }
      _box(
        x,
        floor - h,
        w,
        h,
        r: 1,
        fill: [paper, _shade, _mid, paper, const Color(0xFF55524E)][r.nextInt(5)],
        line: 1.5,
      );
      _line(x + 2, floor - h + 6, x + w - 2, floor - h + 6, .9);
      x += w + .6;
    }
  }

  void _plant() {
    final sway = .03 * sin(_t * .8);
    _c
      ..save()
      ..translate(226, -40)
      ..rotate(sway);
    _line(0, 0, -13, 66, 1.3);
    _line(0, 0, 13, 66, 1.3);
    for (final (x, len, side) in [(-10.0, 40.0, -1.0), (0.0, 26.0, 1.0), (11.0, 48.0, 1.0)]) {
      _c.drawPath(
        Path()
          ..moveTo(x, 68)
          ..quadraticBezierTo(x + side * 14, 76 + len * .3, x + side * 9, 74 + len),
        _ink(1.4),
      );
      for (var i = 0; i < 4; i++) {
        final y = 76 + len * (i + .6) / 4, out = i.isEven ? 1.0 : -1.0;
        _leaf(Offset(x + side * (9 + 2 * sin(i * 1.4)), y), out);
      }
    }
    for (final (a, side) in [(-.9, -1.0), (-.3, 1.0), (.3, -1.0), (.9, 1.0)]) {
      _leaf(Offset(14 * sin(a), 64), side, up: true);
    }
    _shape(
      Path()
        ..moveTo(-17, 64)
        ..lineTo(17, 64)
        ..quadraticBezierTo(15, 86, 0, 87)
        ..quadraticBezierTo(-15, 86, -17, 64)
        ..close(),
    );
    _line(-16, 70, 16, 70, 1);
    _c.restore();
  }

  void _leaf(Offset at, double side, {bool up = false}) {
    final tip = at + Offset(11 * side, up ? -12 : 5);
    _shape(
      Path()
        ..moveTo(at.dx, at.dy)
        ..quadraticBezierTo(at.dx + 3 * side, tip.dy - 5, tip.dx, tip.dy)
        ..quadraticBezierTo(at.dx + 9 * side, tip.dy + 5, at.dx, at.dy),
      _shade,
      1.3,
    );
  }

  void _lights() {
    // Past both sides, for when the scene is wider than the room
    for (var i = -3; i < 7; i++) {
      final a = Offset(-6 + 93.0 * i, 6), b = a + const Offset(93, 0), low = Offset((a.dx + b.dx) / 2, 38);
      _c.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(low.dx, low.dy, b.dx, b.dy),
        _ink(1.3),
      );
      for (var j = 1; j < 5; j++) {
        final t = j / 5, u = 1 - t;
        final at = a * (u * u) + low * (2 * u * t) + b * (t * t);
        final on = .5 + .5 * sin(_t * 1.6 + i * 2.1 + j * 1.3);
        _c
          ..drawCircle(at + const Offset(0, 5), 8, _fill(accentSoft.withValues(alpha: .25 + .55 * on)))
          ..drawOval(Rect.fromCenter(center: at + const Offset(0, 5), width: 5.5, height: 8), _fill(paper))
          ..drawOval(Rect.fromCenter(center: at + const Offset(0, 5), width: 5.5, height: 8), _ink(1.3));
      }
    }
  }

  void _rug() {
    final r = Rect.fromCenter(center: const Offset(180, 394), width: 330, height: 58);
    for (var i = 0; i < 40; i++) {
      final a = i * pi / 20;
      final e = r.center + Offset(cos(a) * r.width / 2, sin(a) * r.height / 2);
      _c.drawLine(e, e + Offset(cos(a) * 6, sin(a) * 5), _ink(1.2));
    }
    _c
      ..drawOval(r, _fill(paper))
      ..drawOval(r, _ink())
      ..drawOval(r.deflate(8), _ink(1.1))
      ..drawOval(r.deflate(13), _fill(_shade));
  }

  // The companion, a round little ghost
  static const _white = Color(0xFFFFFFFF);

  bool get _hoodie => _has('outfit_hoodie');
  bool get _cardigan => _has('outfit_cardigan');

  /// It floats, so there is only a shadow below.
  void _shadow(Pose p) =>
      _c.drawOval(Rect.fromCenter(center: const Offset(180, 376), width: 116 + p.body.dy, height: 12), _fill(_mid));

  /// A point on the ghost, given from between its eyes. The top follows the
  /// head, and sinking makes it wider, so that it squashes like dough.
  Offset _on(Pose p, double x, double y) {
    final a = p.tilt, dx = x * _wide(p), dy = y - 67;
    return Offset(180, 260 + .8 * sin(_t * 1.6)) +
        p.head +
        p.body +
        Offset(dx * cos(a) - dy * sin(a), dx * sin(a) + dy * cos(a));
  }

  double _wide(Pose p) => 1 + p.head.dy * .004;

  /// Head and body in one, down to a wavy edge at [hem].
  Path _ghostPath(Pose p, double hem) {
    final top = _on(p, 0, -25), cx = 180 + p.body.dx, y = hem + p.body.dy;
    final path = Path()..moveTo(top.dx, top.dy);
    void curve(Offset a, Offset b, Offset c) => path.cubicTo(a.dx, a.dy, b.dx, b.dy, c.dx, c.dy);
    curve(_on(p, 46, -25), _on(p, 70, 3), _on(p, 72, 43));
    curve(_on(p, 73, 56), Offset(cx + 74, y - 24), Offset(cx + 74, y));
    // The edge, which ripples a little
    for (var i = 0; i < 4; i++) {
      final from = cx + 74 - 37 * i;
      path.quadraticBezierTo(from - 18.5, y + 15 + 2.5 * sin(_t * 1.4 + i * 1.5), from - 37, y);
    }
    curve(Offset(cx - 74, y - 24), _on(p, -73, 56), _on(p, -72, 43));
    curve(_on(p, -70, 3), _on(p, -46, -25), top);
    return path..close();
  }

  void _ghost(Pose p, {double hem = 334}) {
    final body = _ghostPath(p, hem);
    _c.drawPath(body, _fill(_white));
    if (_hoodie || _cardigan) {
      _c
        ..save()
        ..clipPath(body);
      _clothes(p);
      _c.restore();
    }
    _c.drawPath(body, _ink(2.4));
    final origin = _on(p, 0, 0);
    _c
      ..save()
      ..translate(origin.dx, origin.dy)
      ..rotate(p.tilt);
    _features(p);
    if (_has('hair_bun')) _bun();
    if (_has('bow_pink') || _has('bow_black')) {
      for (final side in [-1.0, 1.0]) {
        _bow(Offset(side * 52 * _wide(p), -7), side * .66, _has('bow_pink') ? bowPink : const Color(0xFF55524E));
      }
    } else if (_has('bow_big')) {
      _bow(const Offset(0, -26), 0, bowPink, 1.5);
    }
    _c.restore();
  }

  /// What it wears, drawn within the outline of the body.
  void _clothes(Pose p) {
    final low = (_hoodie ? 322.0 : 316.0) + p.body.dy;
    final left = _on(p, -84, 24), right = _on(p, 84, 24), dip = _on(p, 0, 42);
    _shape(
      Path()
        ..moveTo(left.dx, left.dy)
        ..quadraticBezierTo(dip.dx, dip.dy, right.dx, right.dy)
        ..lineTo(280, low)
        ..lineTo(80, low)
        ..close(),
      _hoodie ? const Color(0xFFD2CFC9) : const Color(0xFF8F8B85),
    );
    final neck = Offset.lerp(Offset.lerp(left, right, .5), dip, .5)!;
    if (_cardigan) {
      _shape(
        Path()
          ..moveTo(neck.dx - 22, neck.dy - 3)
          ..quadraticBezierTo(neck.dx - 6, neck.dy + 12, neck.dx - 7, low + 2)
          ..lineTo(neck.dx + 7, low + 2)
          ..quadraticBezierTo(neck.dx + 6, neck.dy + 12, neck.dx + 22, neck.dy - 3),
        _white,
        1.6,
      );
      for (final y in [14.0, 26.0]) {
        _c.drawCircle(Offset(neck.dx + 15, neck.dy + y), 2.2, _fill(ink));
      }
    } else {
      // The hood, lying around the neck, and its strings
      final hood = Path()
        ..moveTo(left.dx, left.dy)
        ..quadraticBezierTo(dip.dx, dip.dy, right.dx, right.dy);
      _c
        ..drawPath(hood, _ink(14))
        ..drawPath(hood, _ink(10)..color = _mid);
      _line(neck.dx - 8, neck.dy + 7, neck.dx - 9, neck.dy + 22, 1.7);
      _line(neck.dx + 8, neck.dy + 7, neck.dx + 9, neck.dy + 19, 1.7);
    }
  }

  void _bow(Offset at, double turn, Color fill, [double scale = 1]) {
    _c
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(turn + .03 * sin(_t * 1.6))
      ..scale(scale);
    for (final s in [-1.0, 1.0]) {
      _shape(
        Path()
          ..moveTo(0, 0)
          ..cubicTo(s * 6, -9, s * 15, -13, s * 17, -9)
          ..quadraticBezierTo(s * 20, 0, s * 17, 8)
          ..cubicTo(s * 15, 11, s * 6, 7, 0, 0)
          ..close(),
        fill,
        2 / scale,
      );
    }
    _c
      ..drawCircle(Offset.zero, 4.4, _fill(fill))
      ..drawCircle(Offset.zero, 4.4, _ink(1.9 / scale));
    _c.restore();
  }

  void _bun() {
    const at = Offset(0, -38);
    _c
      ..drawCircle(at, 15, _fill(const Color(0xFF2E2C2B)))
      ..drawArc(Rect.fromCircle(center: at, radius: 9), 3.4, 2.2, false, _ink(1.2)..color = const Color(0xFF77746F));
    _shape(
      Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(0, -26), width: 24, height: 7),
          const Radius.circular(3.5),
        ),
      ),
      _mid,
      1.8,
    );
  }

  /// The pen floats while in use, and otherwise lies beside the book.
  void _pen(Pose p) {
    final at = Offset.lerp(const Offset(246, 292), p.penAt, p.pen)!;
    _c
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(1.2 + (p.penAngle - 1.2) * p.pen);
    _box(-2.4, -26, 4.8, 34, r: 1.5, fill: const Color(0xFF55524E), line: 1.4);
    _shape(
      Path()
        ..moveTo(-2.4, 8)
        ..lineTo(0, 14)
        ..lineTo(2.4, 8)
        ..close(),
      paper,
      1.2,
    );
    _c.restore();
  }

  /// The face, drawn around the middle of its eyes.
  void _features(Pose p) {
    final l = p.look, y = l.dy * .5;
    for (final s in [-1.0, 1.0]) {
      final x = s * 19 + l.dx * .8;
      if (p.lids > .8) {
        // Closed: curved up when happy, down when asleep
        final up = p.smile > .6;
        _c.drawPath(
          Path()
            ..moveTo(x - 6, y + (up ? 2 : 0))
            ..quadraticBezierTo(x, y + (up ? -6 : 5), x + 6, y + (up ? 2 : 0)),
          _ink(2.4),
        );
      } else {
        _c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 6.6, height: 11 * (1 - p.lids * .35)), _fill(ink));
      }
    }
    if (_has('glasses')) {
      for (final s in [-1.0, 1.0]) {
        _c.drawCircle(Offset(s * 19 + l.dx * .8, y), 13, _ink(1.9));
        _line(s * 32 + l.dx * .8, y - 1, s * 42 + l.dx * .8, y - 3, 1.7);
      }
      _line(-6 + l.dx * .8, y - 1, 6 + l.dx * .8, y - 1, 1.8);
    }
    final mx = l.dx * .9, my = y + 9;
    if (p.smile > .9) {
      _shape(
        Path()
          ..moveTo(mx - 6, my - 1)
          ..quadraticBezierTo(mx, my + 12, mx + 6, my - 1)
          ..close(),
        accentSoft,
        1.8,
      );
    } else {
      _c.drawPath(
        Path()
          ..moveTo(mx - 5, my)
          ..quadraticBezierTo(mx, my + 8 * p.smile, mx + 5, my),
        _ink(2),
      );
    }
  }

  // The desk and the things on it
  void _desk() {
    _shape(
      Path()
        ..moveTo(34, 262)
        ..lineTo(326, 262)
        ..lineTo(352, 300)
        ..lineTo(8, 300)
        ..close(),
    );
    _box(8, 300, 344, 11);
    _box(20, 311, 11, 82);
    _box(262, 311, 78, 82);
    for (final y in [318.0, 353.0]) {
      _box(269, y, 64, 30, line: 1.5);
      _c.drawCircle(Offset(301, y + 15), 2.6, _ink(1.5));
    }
  }

  void _deskThings() {
    if (_has('books')) {
      for (final (i, (w, c)) in [(58.0, _mid), (50.0, paper), (54.0, const Color(0xFF55524E))].indexed) {
        final y = 281.0 - i * 10;
        _box(38 + i * 3.0 - (i == 2 ? 4 : 0), y, w, 10, fill: c, line: 1.7);
      }
      // A bookmark ribbon
      _shape(
        Path()
          ..moveTo(84, 272)
          ..lineTo(84, 284)
          ..lineTo(87, 281)
          ..lineTo(90, 284)
          ..lineTo(90, 272),
        accentSoft,
        1.2,
      );
    }
    _lamp();
    if (_has('pen_holder')) {
      for (final (x, tip, c) in [
        (103.0, 236.0, const Color(0xFF55524E)),
        (109.0, 230.0, paper),
        (115.0, 238.0, _mid),
      ]) {
        _c
          ..drawLine(Offset(x, 262), Offset(x + (x - 109) * .6, tip), _ink(5.5))
          ..drawLine(Offset(x, 262), Offset(x + (x - 109) * .6, tip), _ink(2.6)..color = c);
      }
      _box(99, 254, 20, 26, r: 3);
      _line(99, 261, 119, 261, 1.1);
      _c.drawCircle(const Offset(109, 270), 2.6, _fill(accentSoft));
    }
  }

  void _cup(Offset at, {bool held = false}) {
    final bunny = _has('mug');
    if (bunny) {
      for (final x in [-5.0, 5.0]) {
        _c
          ..drawOval(Rect.fromCenter(center: at + Offset(x, -15), width: 6.5, height: 16), _fill(paper))
          ..drawOval(Rect.fromCenter(center: at + Offset(x, -15), width: 6.5, height: 16), _ink(1.6));
      }
    }
    _c.drawArc(Rect.fromCenter(center: at + const Offset(11, 1), width: 12, height: 12), -pi / 2, pi, false, _ink(1.9));
    _box(at.dx - 11, at.dy - 9, 22, 20, r: 5);
    if (bunny) {
      for (final x in [-4.0, 4.0]) {
        _c.drawCircle(at + Offset(x, 0), 1.3, _fill(ink));
      }
      _c
        ..drawOval(Rect.fromCenter(center: at + const Offset(0, 4), width: 3.4, height: 2.4), _fill(accent))
        ..drawCircle(at + const Offset(-7, 4), 1.8, _fill(accentSoft))
        ..drawCircle(at + const Offset(7, 4), 1.8, _fill(accentSoft));
    } else {
      _line(at.dx - 10, at.dy + 3, at.dx + 10, at.dy + 3, 1.1);
    }
    if (!held) {
      for (final x in [-3.0, 4.0]) {
        final w = 2.5 * sin(_t * 1.5 + x), top = at.dy - (bunny ? 26 : 13);
        _c.drawPath(
          Path()
            ..moveTo(at.dx + x, top)
            ..quadraticBezierTo(at.dx + x + 3 + w, top - 6, at.dx + x, top - 11)
            ..quadraticBezierTo(at.dx + x - 3 - w, top - 16, at.dx + x, top - 21),
          _ink(1.1)..color = const Color(0xFF8A8781),
        );
      }
    }
  }

  void _lamp() {
    const x = 312.0, y = 284.0;
    if (_has('lamp_mushroom')) {
      _c.drawCircle(const Offset(x, y - 32), 40, _fill(accentSoft.withValues(alpha: .35)));
      _shape(
        Path()
          ..moveTo(x - 7, y - 28)
          ..quadraticBezierTo(x - 6, y - 10, x - 13, y)
          ..lineTo(x + 13, y)
          ..quadraticBezierTo(x + 6, y - 10, x + 7, y - 28)
          ..close(),
      );
      _shape(
        Path()
          ..moveTo(x - 30, y - 26)
          ..cubicTo(x - 30, y - 64, x + 30, y - 64, x + 30, y - 26)
          ..quadraticBezierTo(x, y - 18, x - 30, y - 26)
          ..close(),
        _shade,
      );
      for (final (dx, dy, r) in [(-14.0, -38.0, 5.0), (6.0, -45.0, 4.0), (16.0, -33.0, 3.5)]) {
        _c
          ..drawCircle(Offset(x + dx, y + dy), r, _fill(paper))
          ..drawCircle(Offset(x + dx, y + dy), r, _ink(1.2));
      }
    } else if (_has('lamp_paper')) {
      final globe = Rect.fromCenter(center: const Offset(x, y - 34), width: 52, height: 50);
      _c.drawCircle(globe.center, 42, _fill(accentSoft.withValues(alpha: .35)));
      _line(x - 9, y - 12, x - 15, y, 2.2);
      _line(x + 9, y - 12, x + 15, y, 2.2);
      _c
        ..drawOval(globe, _fill(paper))
        ..drawOval(globe, _ink());
      for (var i = 1; i < 6; i++) {
        final dy = globe.top + globe.height * i / 6, f = (i - 3) / 3;
        final half = globe.width / 2 * sqrt(1 - f * f) - 1;
        _c.drawPath(
          Path()
            ..moveTo(x - half, dy)
            ..quadraticBezierTo(x, dy + 4, x + half, dy),
          _ink(1),
        );
      }
    } else {
      _shape(
        Path()
          ..moveTo(x - 17, y + 2)
          ..quadraticBezierTo(x, y - 12, x + 17, y + 2)
          ..close(),
      );
      _line(x, y - 6, x + 14, y - 40, 2.6);
      _line(x + 14, y - 40, x - 12, y - 72, 2.6);
      _c
        ..drawCircle(const Offset(x + 14, y - 40), 3.2, _fill(paper))
        ..drawCircle(const Offset(x + 14, y - 40), 3.2, _ink(1.6));
      _c.drawCircle(const Offset(x - 34, y - 44), 34, _fill(accentSoft.withValues(alpha: .35)));
      _shape(
        Path()
          ..moveTo(x - 20, y - 79)
          ..lineTo(x - 7, y - 68)
          ..quadraticBezierTo(x - 9, y - 52, x - 17, y - 45)
          ..lineTo(x - 47, y - 59)
          ..quadraticBezierTo(x - 38, y - 76, x - 20, y - 79)
          ..close(),
        const Color(0xFF55524E),
      );
    }
  }

  void _book(Pose p) {
    // An open notebook, drawn lying on the desk
    _shape(
      Path()
        ..moveTo(128, 270)
        ..quadraticBezierTo(156, 265, 180, 270)
        ..quadraticBezierTo(204, 265, 232, 270)
        ..lineTo(238, 293)
        ..quadraticBezierTo(206, 288, 180, 294)
        ..quadraticBezierTo(154, 288, 122, 293)
        ..close(),
    );
    _line(180, 270, 180, 294, 1.4);
    for (var i = 0; i < 4; i++) {
      final y = 273.5 + i * 4.3;
      _line(133 - i.toDouble(), y, 172, y, .8);
      _line(188, y, 226 + i.toDouble(), y, .8);
    }
    if (p.page > 0 && p.page < 1) {
      final a = pi * p.page, x = 180 + 54 * cos(a), up = 34 * sin(a);
      _shape(
        Path()
          ..moveTo(180, 270)
          ..quadraticBezierTo((180 + x) / 2, 262 - up, x, 270 - up)
          ..lineTo(x + 4 * cos(a), 293 - up)
          ..quadraticBezierTo((180 + x) / 2, 288 - up, 180, 294)
          ..close(),
        paper,
        1.5,
      );
    }
  }

  @override
  bool shouldRepaint(RoomPainter old) => old.room != room || old.time != time || old.view != view;
}
