import 'package:material_ui/material_ui.dart';

import '../data/phrases.dart';
import '../logic/app_state.dart';
import 'icons.dart';

/// One tap and it is gone. Tapping outside or going back counts as a skip.
Future<void> showMoodDialog(BuildContext context, AppState app) async {
  final mood = await showDialog<Mood>(
    context: context,
    barrierColor: const Color(0x1F1A1A1A),
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 20, 14, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('How are you today?', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final m in Mood.values)
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.pop(context, m),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          children: [
                            DoodleIcon(doodleFor(m), size: 46),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(m.label, style: const TextStyle(fontSize: 15)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Skip')),
          ],
        ),
      ),
    ),
  );
  await app.answerMood(mood);
}
