import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/catalog.dart';
import '../logic/app_state.dart';
import '../logic/points.dart';
import '../services/sounds.dart';
import 'widgets.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage(this.app, {super.key});
  final AppState app;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  AppState get app => widget.app;

  @override
  void initState() {
    super.initState();
    unawaited(app.trySound(true));
  }

  @override
  void dispose() {
    unawaited(app.trySound(false));
    super.dispose();
  }

  String _time(int minutes) => TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60).format(context);

  Future<void> _pickTime(bool start) async {
    final w = app.window, was = start ? w.start : w.end;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: was ~/ 60, minute: was % 60),
      helpText: start ? 'Study hours start at' : 'Study hours end at',
    );
    if (t == null || !mounted) return;
    final m = t.hour * 60 + t.minute;
    final next = start ? StudyWindow(m, w.end) : StudyWindow(w.start, m);
    if (next.end - next.start < windowMinutes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The end needs to be at least $windowMinutes minutes after the start.')),
      );
      return;
    }
    await app.setWindow(next);
  }

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.titleMedium, small = Theme.of(context).textTheme.bodySmall;
    Widget header(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
      child: Text(t, style: title),
    );
    const inset = EdgeInsets.symmetric(horizontal: 20);
    void open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              ListTile(
                contentPadding: inset,
                title: Text('Motivational lines', style: title),
                subtitle: Text(switch (app.phrases.length) {
                  0 => 'Write lines for your study buddy to say',
                  1 => '1 line of yours',
                  final n => '$n lines of yours',
                }, style: small),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open(PhrasesPage(app)),
              ),
              header(Slot.view.label),
              Padding(
                padding: inset,
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final i in shopItems.where((i) => i.slot == Slot.view))
                      ChoiceChip(
                        label: Text(i.name),
                        selected: app.room.contains(i.id),
                        onSelected: (_) => app.place(i),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SwitchListTile(
                contentPadding: inset,
                title: Text('Background sound', style: title),
                subtitle: Text('Plays while the timer runs', style: small),
                value: app.soundOn,
                onChanged: (on) => app.setSound(on: on),
              ),
              if (app.soundOn) ...[
                Padding(
                  padding: inset,
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final a in Ambience.values)
                        ChoiceChip(
                          label: Text(a.label),
                          selected: a == app.ambience,
                          onSelected: (_) => app.setSound(type: a),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 8, 0),
                  child: Row(
                    children: [
                      const Text('Volume'),
                      Expanded(
                        child: Slider(
                          value: app.volume,
                          semanticFormatterCallback: (v) => '${(v * 100).round()} percent',
                          onChanged: (v) => app.setSound(level: v),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              header('My study hours'),
              Padding(
                padding: inset,
                child: Text(
                  'Study $windowMinutes minutes in these hours for $windowBonus bonus points. '
                  'Each day in a row adds $streakStep more, up to ${dailyBonus(longestStreakCounted)}.',
                  style: small,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton(onPressed: () => _pickTime(true), child: Text(_time(app.window.start))),
                    const Text('to'),
                    OutlinedButton(onPressed: () => _pickTime(false), child: Text(_time(app.window.end))),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              ListTile(
                contentPadding: inset,
                title: Text('Subjects', style: title),
                subtitle: Text(
                  app.subjects.map((s) => s.name).join(', '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: small,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open(SubjectsPage(app)),
              ),
              SwitchListTile(
                contentPadding: inset,
                title: Text('Keep the screen on', style: title),
                subtitle: Text('While the timer runs. Uses more battery', style: small),
                value: app.keepScreenOn,
                onChanged: app.setKeepScreenOn,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A list of short texts to add, edit and delete.
class _TextsPage extends StatelessWidget {
  const _TextsPage({
    required this.app,
    required this.title,
    required this.noun,
    required this.empty,
    required this.hint,
    required this.max,
    required this.texts,
    required this.save,
    required this.delete,
  });
  final AppState app;
  final String title, noun, empty, hint;
  final int max;
  final List<(int, String)> Function() texts;
  final Future<void> Function(int? id, String text) save;
  final Future<void> Function(int id) delete;

  Future<void> _edit(BuildContext context, [int? id, String was = '']) async {
    final t = await askText(
      context,
      title: id == null ? 'New $noun' : 'Edit $noun',
      initial: was,
      hint: hint,
      max: max,
      lines: max > 40 ? 4 : 1,
    );
    if (t != null) await save(id, t);
  }

  Future<void> _delete(BuildContext context, int id, String text) async {
    final messenger = ScaffoldMessenger.of(context);
    await delete(id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Deleted “$text”', maxLines: 2, overflow: TextOverflow.ellipsis)));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: Text(title)),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add a $noun',
        onPressed: () => _edit(context),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: texts().isEmpty
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Text(empty, style: Theme.of(context).textTheme.bodyLarge),
              )
            : ListView(
                padding: const EdgeInsets.only(bottom: 96),
                children: [
                  for (final (id, text) in texts())
                    ListTile(
                      contentPadding: const EdgeInsets.only(left: 20, right: 8),
                      title: Text(text),
                      onTap: () => _edit(context, id, text),
                      trailing: IconButton(
                        tooltip: 'Delete $text',
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => _delete(context, id, text),
                      ),
                    ),
                ],
              ),
      ),
    ),
  );
}

class PhrasesPage extends StatelessWidget {
  const PhrasesPage(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) => _TextsPage(
    app: app,
    title: 'Motivational lines',
    noun: 'line',
    empty: 'Tap + to add a pep talk or a favorite quote. I’ll say it when you start, pause or finish.',
    hint: 'You’ve done harder things than this',
    max: 140,
    texts: () => [for (final p in app.phrases) (p.id, p.text)],
    save: app.savePhrase,
    delete: app.deletePhrase,
  );
}

class SubjectsPage extends StatelessWidget {
  const SubjectsPage(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) => _TextsPage(
    app: app,
    title: 'Subjects',
    noun: 'subject',
    empty: 'Add the subjects you study.',
    hint: 'Geography',
    max: 24,
    texts: () => [for (final s in app.subjects) (s.id, s.name)],
    save: app.saveSubject,
    delete: app.deleteSubject,
  );
}
