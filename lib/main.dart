import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'data/database.dart';
import 'logic/app_state.dart';
import 'services/alerts.dart';
import 'services/sounds.dart';
import 'ui/home_page.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final alerts = DeviceAlerts();
  await alerts.setUp();
  final db = await AppDatabase.open(p.join(await getDatabasesPath(), 'studybuddy.db'));
  final app = AppState(db, sounds: DeviceSounds(), alerts: alerts);
  await app.load();
  runApp(StudyBuddyApp(app));
}

class StudyBuddyApp extends StatefulWidget {
  const StudyBuddyApp(this.app, {super.key});
  final AppState app;

  @override
  State<StudyBuddyApp> createState() => _StudyBuddyAppState();
}

class _StudyBuddyAppState extends State<StudyBuddyApp> {
  late final _life = AppLifecycleListener(
    onShow: () => widget.app.setVisible(true),
    onHide: () => widget.app.setVisible(false),
  );

  @override
  void initState() {
    super.initState();
    _life;
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Study Buddy',
    debugShowCheckedModeBanner: false,
    theme: appTheme(),
    home: HomePage(widget.app),
  );
}
