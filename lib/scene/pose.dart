import 'dart:math';
import 'dart:ui';

import '../logic/app_state.dart';

/// Where every moving part of the character is. Two poses can be blended, so
/// each action only has to describe its own look.
class Pose {
  const Pose({
    this.head = const Offset(0, 0),
    this.tilt = 0,
    this.look = const Offset(0, 0),
    this.lids = 0,
    this.smile = .5,
    this.body = const Offset(0, 0),
    this.penHand = const Offset(150, 279),
    this.freeHand = const Offset(216, 279),
    this.pen = 1,
    this.penAngle = -.5,
    this.cup = 0,
    this.page = 0,
  });

  /// Moves of the head, and how far the face turns toward [look].
  final Offset head;
  final double tilt;
  final Offset look;

  /// 0 eyes open, 1 closed.
  final double lids;
  final double smile;
  final Offset body;
  final Offset penHand;
  final Offset freeHand;

  /// 1 holding the pen, 0 pen on the desk. The same goes for [cup].
  final double pen;
  final double penAngle;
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
      penHand: o(a.penHand, b.penHand),
      freeHand: o(a.freeHand, b.freeHand),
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
    head: Offset(-2 + 3 * across, 7 + sin(t * .9)),
    tilt: -.05 + .02 * sin(t * .7),
    look: Offset(-5 + 5 * across, 10),
    lids: .45,
    smile: .35,
    penHand: Offset(140 + 30 * across + 1.5 * sin(t * 17), 279 + 2 * sin(t * 13)),
    penAngle: -.5 + .1 * sin(t * 15),
  );
}

Pose _flip(double t) {
  final p = (t / 1.5).clamp(0.0, 1.0);
  return Pose(
    head: const Offset(3, 6),
    tilt: .04,
    look: Offset(8 - 14 * p, 9),
    lids: .4,
    penHand: const Offset(134, 282),
    freeHand: Offset(224 - 62 * p, 278 - 30 * sin(pi * p)),
    page: p,
  );
}

Pose _think(double t) => Pose(
  head: Offset(3, 1 + sin(t * 1.2)),
  tilt: .1,
  look: Offset(7 + 2 * sin(t * .8), -6),
  smile: .1,
  penHand: Offset(157, 203 + 3 * max(0, sin(t * 7))),
  penAngle: .5 + .15 * max(0, sin(t * 7)),
  freeHand: const Offset(200, 278),
);

Pose _stretch(double t) {
  final up = sin(pi * (t / 4).clamp(0.0, 1.0));
  return Pose(
    head: Offset(0, -2 * up),
    tilt: .08 * sin(t * 1.5),
    lids: up > .3 ? 1 : up * 3,
    smile: .8,
    body: Offset(0, -5 * up),
    penHand: Offset(150 - 42 * up, 279 - 140 * up),
    freeHand: Offset(216 + 36 * up, 279 - 140 * up),
    pen: 0,
  );
}

Pose _rest(double t) => Pose(
  head: Offset(20, 64 + 1.5 * sin(t * 1.3)),
  tilt: -.72,
  lids: 1,
  smile: .5,
  body: const Offset(2, 32),
  penHand: const Offset(208, 284),
  freeHand: const Offset(150, 286),
  pen: 0,
);

Pose _sip(double t) {
  final up = sin(pi * (t / 5).clamp(0.0, 1.0)).clamp(0.0, .8) / .8;
  return Pose(
    head: Offset(0, -1 * up),
    tilt: .06 * up,
    look: const Offset(3, 2),
    lids: up > .8 ? 1 : 0,
    penHand: const Offset(150, 282),
    freeHand: Offset(258 - 58 * up, 276 - 78 * up),
    pen: 0,
    cup: 1,
  );
}

Pose _window(double t) => Pose(
  head: Offset(-5, 1 + sin(t)),
  tilt: -.09,
  look: const Offset(-13, -3),
  lids: (t % 3.4) > 3.25 ? 1 : 0,
  penHand: const Offset(150, 282),
  freeHand: const Offset(206, 282),
  pen: 0,
);

Pose _celebrate(double t) {
  final p = _stretch(t);
  return Pose(
    head: p.head,
    tilt: p.tilt,
    lids: 1,
    smile: 1,
    body: p.body,
    penHand: p.penHand,
    freeHand: p.freeHand,
    pen: 1 - (t * 2).clamp(0, 1),
  );
}

Pose _idle(double t) => Pose(
  head: Offset(0, sin(t * 1.2)),
  tilt: .03 * sin(t * .6),
  lids: (t % 4.1) > 3.95 ? 1 : 0,
  smile: .8,
  penHand: const Offset(152, 282),
  freeHand: const Offset(208, 282),
  pen: 0,
);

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
