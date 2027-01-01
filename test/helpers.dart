import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:studybuddy/data/database.dart';
import 'package:studybuddy/logic/app_state.dart';
import 'package:studybuddy/services/alerts.dart';
import 'package:studybuddy/services/sounds.dart';

/// Records what the phone would have been asked to do.
class FakeAlerts extends Alerts {
  List<({DateTime at, String title, String body})> planned = [];
  bool running = false, screenOn = false;
  @override
  Future<void> plan(List<({DateTime at, String title, String body})> alerts) async => planned = alerts;
  @override
  Future<void> showRunning(DateTime countsFrom, {DateTime? endsAt}) async => running = true;
  @override
  Future<void> hideRunning() async => running = false;
  @override
  Future<void> keepScreenOn(bool on) async => screenOn = on;
}

class FakeSounds extends Sounds {
  int chimes = 0;
  Ambience? playing;
  @override
  Future<void> chime() async => chimes++;
  @override
  Future<void> ambience(Ambience? ambience, double volume) async => playing = ambience;
}

Future<AppDatabase> memoryDb() {
  sqfliteFfiInit();
  return AppDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfiNoIsolate);
}

class Bench {
  Bench(this.db, this.time);
  final AppDatabase db;
  DateTime time;
  final alerts = FakeAlerts();
  final sounds = FakeSounds();
  late AppState app;

  static Future<Bench> open({DateTime? at, AppDatabase? db}) async {
    final b = Bench(db ?? await memoryDb(), at ?? DateTime(2027, 1, 4, 15, 50));
    b.app = AppState(b.db, sounds: b.sounds, alerts: b.alerts, clock: () => b.time);
    await b.app.load();
    return b;
  }

  /// Lets the app notice that [d] has passed.
  Future<void> pass(Duration d) async {
    time = time.add(d);
    await Future<void>.delayed(const Duration(milliseconds: 320));
  }

  Future<void> close() async {
    app.dispose();
    await db.close();
  }
}
