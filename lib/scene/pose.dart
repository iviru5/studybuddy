import 'dart:math';
import 'dart:ui';

import '../logic/app_state.dart';

/// Where every moving part of the character is. Two poses can be blended, so
/// each action only has to describe its own look. The ghost has no hands: its
/// pen and cup float.
class Pose {
  const Pose({
    this.head = const Offset(0, 0),
    this.tilt = 0,
    this.look = const Offset(0, 0),
    this.lids = 0,
    this.smile = .5,
    this.body = const Offset(0, 0),
    this.penAt = const Offset(150, 266),
    this.pen = 1,
    this.penAngle = .42,
    this.cup = 0,
    this.page = 0,
  });

  /// Moves of the top of the ghost, which squashes as it sinks, and how far the
  /// face turns toward [look].
  final Offset head;
  final double tilt;
  final Offset look;

  /// 0 eyes open, 1 closed.
  final double lids;
  final double smile;

  /// Moves of the whole ghost.
  final Offset body;

  /// Where the pen floats when [pen] is 1. At 0 it lies on the desk.
  final Offset penAt;
  final double pen;
  final double penAngle;

  /// 0 on the desk, 1 at the mouth.
  final double cup;

  /// How far a page has turned, 0 to 1.
  final double page;

  static Pose lerp(Pose a, Pose b, double t) {
    double d(double x, double y) => x + (y - x) * t;
    Offset o(Offset x, Offset y) => Offset.lerp(x, y, t)!;
    return Pose(
      head: o(a.head, b.head),
      tilt: d(a.tilt, b.tilt),
      look: o(a.look, b.look),
      lids: d(a.lids, b.lids),
      smile: d(a.smile, b.smile),
      body: o(a.body, b.body),
      penAt: o(a.penAt, b.penAt),
      pen: d(a.pen, b.pen),
      penAngle: d(a.penAngle, b.penAngle),
      cup: d(a.cup, b.cup),
      page: b.page,
    );
  }
}

typedef _Act = ({double seconds, Pose Function(double t) pose});

/// Writing moves along a line, then back to the start of the next one.
Pose _write(double t) {
  final line = (t % 3.2) / 3.2;
  final across = line < .88 ? line / .88 : 1 - (line - .88) / .12;
  return Pose(
    head: Offset(-2 + 3 * across, 4 + sin(t * .9)),
    tilt: -.03 + .02 * sin(t * .7),
    look: Offset(-5 + 5 * across, 8),
    lids: .45,
    smile: .35,
    penAt: Offset(136 + 32 * across + 1.5 * sin(t * 17), 266 + 2 * sin(t * 13)),
    penAngle: .42 + .07 * sin(t * 15),
  );
}

Pose _flip(double t) {
  final p = (t / 1.5).clamp(0.0, 1.0);
  return Pose(
    head: const Offset(2, 4),
    tilt: .03,
    look: Offset(8 - 14 * p, 8),
    lids: .4,
    penAt: const Offset(118, 256),
    penAngle: .2,
    page: p,
  );
}

/// The pen floats up and taps the side of the head.
Pose _think(double t) => Pose(
  head: Offset(3, sin(t * 1.2)),
  tilt: .07,
  look: Offset(7 + 2 * sin(t * .8), -5),
  smile: .1,
  penAt: Offset(97 + 4 * max(0, sin(t * 7)), 212 + 2 * sin(t * 1.5)),
  penAngle: -.5 + .2 * max(0, sin(t * 7)),
);

Pose _stretch(double t) {
  final up = sin(pi * (t / 4).clamp(0.0, 1.0));
  return Pose(head: Offset(0, -14 * up), tilt: .07 * up * sin(t * 2.4), lids: up > .3 ? 1 : up * 3, smile: .8, pen: 0);
}

Pose _rest(double t) => Pose(head: Offset(4, 30 + 2 * sin(t * 1.3)), tilt: -.1, lids: 1, smile: .5, pen: 0);

Pose _sip(double t) {
  final up = sin(pi * (t / 5).clamp(0.0, 1.0)).clamp(0.0, .8) / .8;
  return Pose(tilt: -.04 * up, look: const Offset(3, 2), lids: up > .8 ? 1 : 0, pen: 0, cup: up);
}

Pose _window(double t) =>
    Pose(head: Offset(-5, 1 + sin(t)), tilt: -.06, look: const Offset(-13, -3), lids: (t % 3.4) > 3.25 ? 1 : 0, pen: 0);

/// Little hops that die down.
Pose _celebrate(double t) {
  final left = 1 - (t / 4).clamp(0.0, 1.0), hop = (sin(t * 5)).abs() * left;
  return Pose(
    head: Offset(0, 5 * left - 12 * hop),
    tilt: .06 * left * sin(t * 5),
    lids: 1,
    smile: 1,
    body: Offset(0, -12 * hop),
    pen: 1 - (t * 2).clamp(0, 1),
  );
}

Pose _idle(double t) =>
    Pose(head: Offset(0, sin(t * 1.2)), tilt: .02 * sin(t * .6), lids: (t % 4.1) > 3.95 ? 1 : 0, smile: .8, pen: 0);

const Map<Companion, List<_Act>> _acts = {
  Companion.studying: [
    (seconds: 13, pose: _write),
    (seconds: 2.4, pose: _flip),
    (seconds: 10, pose: _write),
    (seconds: 7, pose: _think),
    (seconds: 8, pose: _write),
    (seconds: 4, pose: _stretch),
  ],
  Companion.resting: [(seconds: 13, pose: _rest), (seconds: 5, pose: _sip), (seconds: 9, pose: _window)],
  Companion.finished: [(seconds: 4, pose: _celebrate), (seconds: double.infinity, pose: _idle)],
  Companion.idle: [(seconds: double.infinity, pose: _idle)],
};

const _blend = .7;

/// The pose [t] seconds after the companion began [what], coming from [from].
Pose poseAt(Companion what, double t, Pose from) {
  final acts = _acts[what]!;
  final loop = acts.fold(0.0, (sum, a) => sum + a.seconds);
  var local = loop.isFinite ? t % loop : t;
  var i = 0;
  while (local >= acts[i].seconds) {
    local -= acts[i].seconds;
    i++;
  }
  final pose = acts[i].pose(local);
  if (local >= _blend) return pose;
  final first = t < acts.first.seconds;
  final before = acts[(i - 1 + acts.length) % acts.length];
  final previous = first ? from : before.pose(before.seconds);
  return Pose.lerp(previous, pose, Curves01.easeInOut(local / _blend));
}

abstract final class Curves01 {
  static double easeInOut(double t) => t * t * (3 - 2 * t);
}
