import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import 'theme.dart';

/// Plain text pills for choosing a subject, or none.
class SubjectPills extends StatelessWidget {
  const SubjectPills({super.key, required this.subjects, required this.selected, required this.onPick, this.onEdit});
  final List<Subject> subjects;
  final int? selected;
  final ValueChanged<int?> onPick;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [
      for (final s in subjects)
        ChoiceChip(label: Text(s.name), selected: s.id == selected, onSelected: (on) => onPick(on ? s.id : null)),
      if (onEdit != null)
        ActionChip(
          label: const Text('Edit subjects'),
          side: const BorderSide(color: hairline),
          onPressed: onEdit,
        ),
    ],
  );
}

/// Asks for a line of text. Null means she changed her mind.
Future<String?> askText(
  BuildContext context, {
  required String title,
  String initial = '',
  String hint = '',
  int max = 80,
  int lines = 1,
}) => showDialog<String>(context: context, builder: (_) => _TextDialog(title, initial, hint, max, lines));

class _TextDialog extends StatefulWidget {
  const _TextDialog(this.title, this.initial, this.hint, this.max, this.lines);
  final String title, initial, hint;
  final int max, lines;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() {
    final t = _text.text.trim();
    if (t.isNotEmpty) Navigator.pop(context, t);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.title),
    titleTextStyle: Theme.of(context).textTheme.titleLarge,
    content: TextField(
      controller: _text,
      autofocus: true,
      maxLength: widget.max,
      minLines: 1,
      maxLines: widget.lines,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      decoration: InputDecoration(hintText: widget.hint, counterText: ''),
      onSubmitted: (_) => _save(),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(onPressed: _save, child: const Text('Save')),
    ],
  );
}

/// Text with an ink line that draws itself through when [struck].
class StrikeText extends StatelessWidget {
  const StrikeText(this.text, {super.key, required this.struck, required this.style});
  final String text;
  final bool struck;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: struck ? 1 : 0),
    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 550),
    curve: Curves.easeInOut,
    builder: (context, t, _) => CustomPaint(
      foregroundPainter: _StrikePainter(
        text,
        DefaultTextStyle.of(context).style.merge(style),
        t,
        MediaQuery.textScalerOf(context),
        Directionality.of(context),
      ),
      child: Text(text, style: style.copyWith(color: Color.lerp(ink, grey, t))),
    ),
  );
}

class _StrikePainter extends CustomPainter {
  _StrikePainter(this.text, this.style, this.t, this.scaler, this.direction);
  final String text;
  final TextStyle style;
  final double t;
  final TextScaler scaler;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    if (t == 0) return;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textScaler: scaler,
      textDirection: direction,
    )..layout(maxWidth: size.width);
    final lines = painter.computeLineMetrics();
    var left = t * lines.fold(0.0, (sum, l) => sum + l.width);
    final pen = Paint()
      ..color = ink
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final l in lines) {
      if (left <= 0) break;
      final w = left.clamp(0.0, l.width), y = l.baseline - l.ascent * .3;
      // A slight wave, like a line drawn without a ruler
      canvas.drawPath(
        Path()
          ..moveTo(l.left - 2, y + 1)
          ..quadraticBezierTo(l.left + w * .5, y - 2.5, l.left + w + 2, y),
        pen,
      );
      left -= l.width;
    }
    painter.dispose();
  }

  @override
  bool shouldRepaint(_StrikePainter old) => old.t != t || old.text != text;
}

class SheetFrame extends StatelessWidget {
  const SheetFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: paper,
      border: Border(top: BorderSide(color: ink, width: 2)),
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(top: false, child: child),
    ),
  );
}
