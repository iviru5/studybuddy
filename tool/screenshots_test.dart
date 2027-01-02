// Draws the screens into docs/screens:  flutter test tool/screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:studybuddy/data/catalog.dart';
import 'package:studybuddy/data/phrases.dart';
import 'package:studybuddy/main.dart';
import 'package:studybuddy/scene/pose.dart';
import 'package:studybuddy/scene/room_painter.dart';

import '../test/helpers.dart';

void main() {
  testWidgets('screens', (t) async {
    t.view
      ..physicalSize = const Size(786, 1704)
      ..devicePixelRatio = 2;
    await t.runAsync(() async {
      final klee = FontLoader('KleeOne')
        ..addFont(rootBundle.load('assets/fonts/KleeOne-400.ttf'))
        ..addFont(rootBundle.load('assets/fonts/KleeOne-600.ttf'));
      final icons = FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await klee.load();
      await icons.load();
    });
    final key = GlobalKey();
    Future<void> settle([int ms = 1600]) async {
      for (var i = 0; i < 4; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(Duration(milliseconds: ms ~/ 4));
      }
    }

    Future<void> save(String name) => t.runAsync(() async {
      final box = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('docs/screens/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    Future<void> tap(Finder f) async {
      await t.tap(f);
      await settle();
    }

    final b = (await t.runAsync(() => Bench.open(at: DateTime(2027, 1, 4, 16, 5))))!;
    final app = b.app;
    await t.runAsync(() async {
      for (final (title, s) in [
        ('Finish algebra worksheet', 0),
        ('Read chapter four', 1),
        ('Label the plant cell diagram', 2),
      ]) {
        await b.db.addTask('2027-01-04', title, app.subjects[s].id);
      }
      await b.db.addTask('2027-01-04', 'Pack my bag for tomorrow', null);
      // Sample points for the pictures
      for (var d = 1; d <= 14; d++) {
        final s = DateTime(2026, 12, d, 12);
        await b.db.addSession(
          start: s,
          end: s,
          studied: const Duration(minutes: 100),
          inWindow: Duration.zero,
          subjectId: null,
        );
      }
    });

    await t.pumpWidget(RepaintBoundary(key: key, child: StudyBuddyApp(app)));
    await settle();
    await save('1-mood');
    await tap(find.text('Calm'));
    for (final id in ['mug', 'books', 'fairy_lights', 'plant', 'cat', 'bow_pink']) {
      await t.runAsync(() => app.buy(itemById(id)));
    }
    await t.runAsync(() => app.setTimerSubject(app.subjects[0].id));
    await tap(find.text('Start'));
    b.time = b.time.add(const Duration(minutes: 24, seconds: 18));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await settle();
    await save('2-studying');

    await tap(find.byTooltip('Today’s tasks'));
    await tap(find.byType(Checkbox).first);
    await save('3-tasks');
    await t.tapAt(const Offset(100, 20));
    await settle();

    b.time = b.time.add(const Duration(minutes: 21));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await settle();
    await save('4-break');
    await tap(find.text('Take a break'));
    await settle(2400);
    await save('5-resting');
    await tap(find.text('Stop'));
    await save('6-finished');

    await tap(find.byKey(const Key('points')));
    await t.ensureVisible(find.byKey(const Key('item-bow_big')));
    await settle();
    await tap(find.byKey(const Key('item-bow_big')));
    await save('7-room');
    await tap(find.byType(BackButton));
    await tap(find.byTooltip('Settings'));
    await tap(find.text('Background sound'));
    await save('8-settings');
    await tap(find.byType(BackButton));
    t.view.physicalSize = const Size(1704, 786);
    await tap(find.text('Start'));
    await settle(2400);
    await save('9-sideways');
    await tap(find.byTooltip('Today’s tasks'));
    await save('10-sideways-tasks');
    await t.tapAt(const Offset(840, 380));
    await settle();
    await tap(find.byKey(const Key('points')));
    await save('11-sideways-room');
    await tap(find.byType(BackButton));
    expect(app.mood, Mood.calm);

    // The app icon: the companion, close up
    await t.runAsync(() async {
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      c.drawRect(const Rect.fromLTWH(0, 0, 1024, 1024), Paint()..color = const Color(0xFFF0DAD6));
      c.translate(112, 112);
      RoomPainter(
        room: starterRoom,
        pose: () => const Pose(smile: .8, pen: 0),
        ghostOnly: true,
        view: const Rect.fromLTWH(85, 143, 190, 190),
      ).paint(c, const Size(800, 800));
      final png = await (await rec.endRecording().toImage(1024, 1024)).toByteData(format: ui.ImageByteFormat.png);
      File('tool/icon.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    await t.pumpWidget(const SizedBox());
    await t.runAsync(b.close);
  });
}
