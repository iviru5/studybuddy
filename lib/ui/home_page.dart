import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../logic/app_state.dart';
import '../logic/study_timer.dart';
import '../scene/study_scene.dart';
import 'icons.dart';
import 'mood_dialog.dart';
import 'session_sheet.dart';
import 'settings_page.dart';
import 'shop_page.dart';
import 'task_sheet.dart';
import 'theme.dart';

/// 62:05, or 1:02:05 from an hour on.
String clockText(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
}

class HomePage extends StatefulWidget {
  const HomePage(this.app, {super.key});
  final AppState app;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _timerKey = GlobalKey(), _scene = GlobalKey();
  bool _moodShown = false;
  AppState get app => widget.app;

  @override
  void initState() {
    super.initState();
    app.addListener(_maybeAskMood);
    _maybeAskMood();
  }

  @override
  void dispose() {
    app.removeListener(_maybeAskMood);
    super.dispose();
  }

  void _maybeAskMood() {
    if (!app.askMood || _moodShown) return;
    _moodShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) await showMoodDialog(context, app);
      _moodShown = false;
    });
  }

  bool get _wide => MediaQuery.orientationOf(context) == Orientation.landscape;

  void _openTasks() {
    // The sheet stops just below the timer, or beside it, so that it stays in sight.
    final box = _timerKey.currentContext!.findRenderObject()! as RenderBox;
    final scene = _scene.currentContext!.findRenderObject()! as RenderBox;
    _wide
        ? showTaskSheet(context, app, maxTop: 12, maxWidth: scene.localToGlobal(Offset(scene.size.width, 0)).dx)
        : showTaskSheet(context, app, maxTop: box.localToGlobal(Offset(0, box.size.height)).dy + 8);
  }

  void _open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) => Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: _wide
            ? Row(
                children: [
                  Expanded(flex: 11, child: _companion()),
                  const VerticalDivider(width: 1.6, color: ink, thickness: 1.6),
                  Expanded(
                    flex: 9,
                    child: Column(
                      children: [
                        _topBar(context),
                        Expanded(
                          child: Center(
                            child: FittedBox(fit: BoxFit.scaleDown, child: _face()),
                          ),
                        ),
                        _controls(context),
                      ],
                    ),
                  ),
                ],
              )
            : Column(
                children: [
                  _topBar(context),
                  _face(),
                  Expanded(child: _companion()),
                  _controls(context),
                ],
              ),
      ),
    ),
  );

  Widget _face() => KeyedSubtree(key: _timerKey, child: _timerFace(context));

  Widget _topBar(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 6, 8, 0),
    child: Row(
      children: [
        Expanded(
          child: ValueListenableBuilder(
            valueListenable: app.tick,
            builder: (context, now, _) {
              final t = MaterialLocalizations.of(context).formatTimeOfDay(
                TimeOfDay.fromDateTime(now),
                alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
              );
              return Semantics(
                label: 'The time is $t',
                excludeSemantics: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    t,
                    key: const Key('clock'),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                  ),
                ),
              );
            },
          ),
        ),
        TextButton(
          key: const Key('points'),
          onPressed: () => _open(ShopPage(app)),
          style: TextButton.styleFrom(foregroundColor: ink, padding: const EdgeInsets.symmetric(horizontal: 12)),
          child: Semantics(
            label: '${app.points} points. Open the room shop',
            excludeSemantics: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const DoodleIcon(Doodle.drop, size: 22),
                const SizedBox(width: 6),
                Text('${app.points}', style: const TextStyle(fontSize: 19)),
              ],
            ),
          ),
        ),
        IconButton(tooltip: 'Settings', onPressed: () => _open(SettingsPage(app)), icon: const DoodleIcon(Doodle.gear)),
      ],
    ),
  );

  Widget _timerFace(BuildContext context) {
    final idle = app.timer.phase == TimerPhase.idle;
    final subject = app.subjects.where((s) => s.id == app.subjectId).firstOrNull?.name;
    final mode = app.timer.target == null ? 'Count up' : '${app.timer.target!.inMinutes} min timer';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: ValueListenableBuilder(
            valueListenable: app.tick,
            builder: (_, now, _) => Text(
              clockText(app.timer.display(now)),
              key: const Key('timer'),
              textScaler: TextScaler.noScaling,
              style: const TextStyle(fontSize: 84, height: 1.1, fontWeight: FontWeight.w400),
            ),
          ),
        ),
        ActionChip(
          key: const Key('session'),
          onPressed: () => showSessionSheet(context, app),
          label: Text(idle ? '$mode · ${subject ?? 'Any subject'}' : subject ?? 'Add a subject'),
          avatar: const Icon(Icons.expand_more, size: 18, color: ink),
        ),
      ],
    );
  }

  Widget _companion() => Stack(
    children: [
      Positioned.fill(
        top: 34,
        child: StudyScene(key: _scene, companion: app.companion, room: app.room),
      ),
      Align(
        alignment: Alignment.topCenter,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: app.bubble == null ? const SizedBox.shrink() : _Bubble(app, key: ValueKey(app.bubble)),
          ),
        ),
      ),
    ],
  );

  Widget _controls(BuildContext context) {
    final phase = app.timer.phase;
    return Container(
      color: _wide ? paper : floor,
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + MediaQuery.viewPaddingOf(context).bottom),
      child: Row(
        children: [
          SizedBox(width: _wide ? 0 : 68),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  if (phase == TimerPhase.running)
                    FilledButton(onPressed: app.pause, child: const Text('Pause'))
                  else
                    FilledButton(
                      onPressed: app.start,
                      child: Text(phase == TimerPhase.paused ? 'Keep going' : 'Start'),
                    ),
                  if (phase != TimerPhase.idle) ...[
                    const SizedBox(width: 12),
                    OutlinedButton(onPressed: app.stop, child: const Text('Stop')),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: FloatingActionButton(
              onPressed: _openTasks,
              tooltip: 'Today’s tasks',
              child: const DoodleIcon(Doodle.list, size: 26),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    container: true,
    child: Container(
      margin: const EdgeInsets.only(top: 12),
      constraints: BoxConstraints(maxWidth: min(340, MediaQuery.sizeOf(context).width - 40)),
      child: CustomPaint(
        painter: _BubblePainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(app.bubble!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, height: 1.3)),
              if (app.breakPrompt) ...[
                const SizedBox(height: 6),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  children: [
                    FilledButton(onPressed: app.pause, child: const Text('Take a break')),
                    TextButton(onPressed: app.keepGoing, child: const Text('Keep going')),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _BubblePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final body = Path()
      ..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.width, size.height - 12), const Radius.circular(18)));
    final mid = size.width / 2, y = size.height - 12;
    final tail = Path()
      ..moveTo(mid - 9, y - 2)
      ..quadraticBezierTo(mid - 1, y + 5, mid + 1, y + 12)
      ..quadraticBezierTo(mid + 6, y + 4, mid + 8, y - 2)
      ..close();
    final p = Path.combine(PathOperation.union, body, tail);
    canvas
      ..drawPath(p, Paint()..color = const Color(0xFFFFFFFF))
      ..drawPath(
        p,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 1.8,
      );
  }

  @override
  bool shouldRepaint(_BubblePainter old) => false;
}
