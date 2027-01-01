import 'package:material_ui/material_ui.dart';

import '../logic/app_state.dart';
import '../logic/study_timer.dart';
import 'settings_page.dart';
import 'widgets.dart';

/// How long to study, and for which subject.
Future<void> showSessionSheet(BuildContext context, AppState app) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  barrierColor: const Color(0x1F1A1A1A),
  builder: (context) => SheetFrame(
    child: ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final idle = app.timer.phase == TimerPhase.idle;
        final minutes = app.timer.target?.inMinutes;
        void set(int? m) => app.setTarget(m == null ? null : Duration(minutes: m));
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (idle) ...[
                Text('How long?', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(label: const Text('Count up'), selected: minutes == null, onSelected: (_) => set(null)),
                    for (final m in [15, 25, 45, 60])
                      ChoiceChip(label: Text('$m min'), selected: minutes == m, onSelected: (_) => set(m)),
                  ],
                ),
                if (minutes != null)
                  Row(
                    children: [
                      IconButton(
                        tooltip: '5 minutes less',
                        onPressed: minutes > 5 ? () => set(minutes - 5) : null,
                        icon: const Icon(Icons.remove),
                      ),
                      SizedBox(
                        width: 84,
                        child: Text(
                          '$minutes min',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        tooltip: '5 minutes more',
                        onPressed: minutes < 180 ? () => set(minutes + 5) : null,
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                const SizedBox(height: 14),
              ],
              Text('Which subject?', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              SubjectPills(
                subjects: app.subjects,
                selected: app.subjectId,
                onPick: app.setTimerSubject,
                onEdit: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SubjectsPage(app))),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
              ),
            ],
          ),
        );
      },
    ),
  ),
);
