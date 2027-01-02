import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../logic/app_state.dart';
import 'pose.dart';
import 'room_painter.dart';

/// The living room scene. Runs its own ticker, which stops when it is off screen.
class StudyScene extends StatefulWidget {
  const StudyScene({super.key, required this.companion, required this.room});
  final Companion companion;
  final Set<String> room;

  @override
  State<StudyScene> createState() => _StudySceneState();
}

class _StudySceneState extends State<StudyScene> with SingleTickerProviderStateMixin {
  final _time = ValueNotifier(0.0);
  late final Ticker _ticker = createTicker((d) => _time.value = d.inMicroseconds / 1e6);
  double _since = 0;
  Pose _from = const Pose(pen: 0);
  bool _still = false;

  Pose get _pose => poseAt(widget.companion, _still ? 3 : _time.value - _since, _from);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (_still) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      // A restarted ticker counts from zero again.
      _since = 0;
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(StudyScene old) {
    super.didUpdateWidget(old);
    if (old.companion != widget.companion) {
      _from = poseAt(old.companion, _still ? 3 : _time.value - _since, _from);
      _since = _time.value;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: switch (widget.companion) {
      Companion.studying => 'Your study companion is writing at its desk',
      Companion.resting => 'Your study companion is resting',
      Companion.finished => 'Your study companion is smiling and stretching',
      Companion.idle => 'Your study companion is waiting at its desk',
    },
    child: RepaintBoundary(
      child: ValueListenableBuilder(
        valueListenable: _time,
        builder: (_, time, _) => CustomPaint(
          painter: RoomPainter(room: widget.room, pose: () => _pose, time: time),
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
}
