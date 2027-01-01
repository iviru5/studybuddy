import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:studybuddy/main.dart';

import 'helpers.dart';

/// Builds every screen on a small phone with large text, where an overflow
/// would fail the test.
void main() {
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 4; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 400));
    }
  }

  testWidgets('the main path works on a small phone', (t) async {
    t.view
      ..physicalSize = const Size(320, 600)
      ..devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    final b = (await t.runAsync(Bench.open))!;
    Future<void> tap(Finder f) async {
      await t.tap(f);
      await settle(t);
    }

    await t.pumpWidget(StudyBuddyApp(b.app));
    await settle(t);
    expect(find.text('How are you today?'), findsOneWidget);
    await tap(find.text('Tired'));
    expect(find.text('How are you today?'), findsNothing);

    await tap(find.text('Start'));
    b.time = b.time.add(const Duration(minutes: 45));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 320)));
    await settle(t);
    expect(find.text('45:00'), findsOneWidget);
    expect(find.text('Take a break'), findsOneWidget);
    await tap(find.text('Take a break'));
    expect(find.text('Keep going'), findsOneWidget);

    await tap(find.byTooltip('Today’s tasks'));
    final timerBottom = t.getBottomLeft(find.byKey(const Key('timer'))).dy;
    expect(t.getTopLeft(find.byKey(const Key('new-task'))).dy, greaterThan(timerBottom));
    await t.enterText(find.byKey(const Key('new-task')), 'Read chapter four and answer every question at the end');
    await settle(t);
    await tap(find.widgetWithText(ChoiceChip, 'English'));
    await tap(find.byTooltip('Add task'));
    expect(find.byType(Checkbox), findsOneWidget);
    await tap(find.byType(Checkbox));
    expect(b.app.points, 15);
    await tap(find.byTooltip('Day after'));
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(find.byType(Checkbox), findsNothing);
    await t.tapAt(const Offset(10, 10));
    await settle(t);

    await tap(find.text('Stop'));
    expect(b.app.points, greaterThanOrEqualTo(60));

    await tap(find.byKey(const Key('points')));
    expect(find.text('My room'), findsOneWidget);
    await t.scrollUntilVisible(
      find.byKey(const Key('item-pen_holder')),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(find.byKey(const Key('item-pen_holder')));
    await settle(t);
    await tap(find.byKey(const Key('item-pen_holder')));
    await tap(find.text('Unlock for 40'));
    expect(b.app.room, contains('pen_holder'));
    await tap(find.byType(BackButton));

    await tap(find.byTooltip('Settings'));
    await tap(find.text('Background sound'));
    expect(find.text('Fireplace'), findsOneWidget);
    await t.scrollUntilVisible(find.text('My phrases'), 120, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.text('My phrases'));
    await settle(t);
    await tap(find.text('My phrases'));
    await tap(find.byTooltip('Add a phrase'));
    await t.enterText(find.byType(TextField), 'You’ve got this');
    await tap(find.text('Save'));
    expect(find.text('You’ve got this'), findsOneWidget);

    await t.pumpWidget(const SizedBox());
    await t.runAsync(b.close);
  });
}
