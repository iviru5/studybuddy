import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../logic/app_state.dart';
import '../logic/points.dart';
import 'settings_page.dart';
import 'theme.dart';
import 'widgets.dart';

/// [maxTop] and [maxWidth] are how far the sheet may reach, so the timer stays
/// in view.
Future<void> showTaskSheet(
  BuildContext context,
  AppState app, {
  required double maxTop,
  double maxWidth = double.infinity,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  barrierColor: Colors.transparent,
  constraints: const BoxConstraints(),
  builder: (context) {
    final h = MediaQuery.sizeOf(context).height;
    // Tapping beside a narrow sheet closes it, like tapping above it.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: () => Navigator.pop(context),
      child: Align(
        alignment: Alignment.bottomLeft,
        heightFactor: 1,
        child: GestureDetector(
          excludeFromSemantics: true,
          onTap: () {},
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: max(h - maxTop, 260), maxWidth: maxWidth),
            child: SheetFrame(child: _TaskList(app)),
          ),
        ),
      ),
    );
  },
);

class _TaskList extends StatefulWidget {
  const _TaskList(this.app);
  final AppState app;

  @override
  State<_TaskList> createState() => _TaskListState();
}

class _TaskListState extends State<_TaskList> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  late DateTime _day = widget.app.now();
  List<StudyTask> _tasks = [];
  int? _subject;
  int? _editing;
  ({StudyTask task, String day})? _deleted;
  AppState get app => widget.app;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    app.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    app.removeListener(_load);
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final key = dayKey(_day);
    final tasks = await app.db.tasks(key);
    if (mounted && key == dayKey(_day)) setState(() => _tasks = tasks);
  }

  void _go(DateTime day) {
    setState(() {
      _day = day;
      _tasks = [];
      _deleted = null;
    });
    _stopEditing();
    _load();
  }

  void _stopEditing() => setState(() {
    _editing = null;
    _text.clear();
  });

  Future<void> _save() async {
    final title = _text.text.trim();
    if (title.isEmpty) return;
    final id = _editing;
    id == null ? await app.db.addTask(dayKey(_day), title, _subject) : await app.db.editTask(id, title, _subject);
    _stopEditing();
    if (id == null) {
      _focus.requestFocus(); // ready for the next one
    } else {
      _focus.unfocus();
    }
    await _load();
  }

  void _edit(StudyTask t) {
    setState(() {
      _editing = t.id;
      _subject = app.subjects.any((s) => s.id == t.subjectId) ? t.subjectId : null;
      _text.text = t.title;
    });
    _focus.requestFocus();
  }

  Future<void> _delete(StudyTask t) async {
    await app.db.deleteTask(t.id);
    if (_editing == t.id) _stopEditing();
    setState(() => _deleted = (task: t, day: dayKey(_day)));
    await _load();
  }

  Future<void> _undo() async {
    final d = _deleted!;
    setState(() => _deleted = null);
    await app.db.addTask(d.day, d.task.title, d.task.subjectId, id: d.task.id, done: d.task.done);
    await _load();
  }

  String _dayName(BuildContext context) {
    final now = app.now();
    for (final (n, name) in [(0, 'Today'), (1, 'Tomorrow'), (-1, 'Yesterday')]) {
      if (dayKey(addDays(now, n)) == dayKey(_day)) return name;
    }
    return MaterialLocalizations.of(context).formatMediumDate(_day);
  }

  Future<void> _pickDay() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime(_day.year + 5),
    );
    if (d != null) _go(d);
  }

  @override
  Widget build(BuildContext context) {
    final typing = _focus.hasFocus || _editing != null;
    // A keyboard on a sideways phone leaves room for little else.
    final tight = typing && MediaQuery.sizeOf(context).height - MediaQuery.viewInsetsOf(context).bottom < 260;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!tight)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Day before',
                  onPressed: () => _go(addDays(_day, -1)),
                  icon: const Icon(Icons.chevron_left),
                ),
                Flexible(
                  child: TextButton(
                    onPressed: _pickDay,
                    child: Text(
                      _dayName(context),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Day after',
                  onPressed: () => _go(addDays(_day, 1)),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
        Flexible(
          child: _tasks.isEmpty
              ? const Padding(
                  padding: EdgeInsets.fromLTRB(24, 14, 24, 22),
                  child: Text('Nothing here yet. What’s first?', style: TextStyle(color: grey)),
                )
              : ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(8, 0, 4, 4),
                  children: [for (final t in _tasks) _row(t)],
                ),
        ),
        if (_deleted != null)
          Padding(
            padding: const EdgeInsets.only(left: 22, right: 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Task deleted', style: TextStyle(color: grey)),
                ),
                TextButton(onPressed: _undo, child: const Text('Undo')),
              ],
            ),
          ),
        if (typing)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SubjectPills(
              subjects: app.subjects,
              selected: _subject,
              onPick: (id) => setState(() => _subject = id),
              onEdit: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SubjectsPage(app))),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 8, 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('new-task'),
                  controller: _text,
                  focusNode: _focus,
                  maxLength: 120,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(hintText: _editing == null ? 'Add a task' : 'Edit task', counterText: ''),
                  onEditingComplete: () {}, // keeps the keyboard up for the next task
                  onSubmitted: (_) => _save(),
                ),
              ),
              if (_editing != null)
                IconButton(
                  tooltip: 'Cancel',
                  onPressed: () {
                    _stopEditing();
                    _focus.unfocus();
                  },
                  icon: const Icon(Icons.close),
                ),
              IconButton(
                tooltip: _editing == null ? 'Add task' : 'Save task',
                onPressed: _save,
                icon: Icon(_editing == null ? Icons.add : Icons.check),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(StudyTask t) {
    final subject = app.subjects.where((s) => s.id == t.subjectId).firstOrNull?.name;
    return Row(
      key: ValueKey(t.id),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Checkbox(
          value: t.done,
          onChanged: (v) => app.setTaskDone(t, v!),
          semanticLabel: t.title,
          activeColor: accentSoft,
          checkColor: ink,
          side: const BorderSide(color: ink, width: 1.8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
        Expanded(
          child: InkWell(
            onTap: () => _edit(t),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: StrikeText(t.title, struck: t.done, style: const TextStyle(fontSize: 17, height: 1.3)),
            ),
          ),
        ),
        if (subject != null)
          Container(
            margin: const EdgeInsets.only(left: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            constraints: const BoxConstraints(maxWidth: 110),
            decoration: const ShapeDecoration(
              shape: StadiumBorder(side: BorderSide(color: ink, width: 1.2)),
            ),
            child: Text(subject, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14)),
          ),
        IconButton(
          tooltip: 'Delete ${t.title}',
          onPressed: () => _delete(t),
          icon: const Icon(Icons.close, size: 18, color: grey),
        ),
      ],
    );
  }
}
