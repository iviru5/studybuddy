import 'package:sqflite/sqflite.dart';

import '../logic/points.dart';
import 'catalog.dart';
import 'phrases.dart';

const _schema = [
  '''CREATE TABLE subjects(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL)''',
  '''CREATE TABLE tasks(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    day TEXT NOT NULL,
    title TEXT NOT NULL,
    subject_id INTEGER REFERENCES subjects(id) ON DELETE SET NULL,
    done INTEGER NOT NULL DEFAULT 0)''',
  'CREATE INDEX tasks_by_day ON tasks(day)',
  '''CREATE TABLE sessions(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    day TEXT NOT NULL,
    started_at INTEGER NOT NULL,
    ended_at INTEGER NOT NULL,
    seconds INTEGER NOT NULL,
    window_seconds INTEGER NOT NULL,
    subject_id INTEGER REFERENCES subjects(id) ON DELETE SET NULL)''',
  'CREATE INDEX sessions_by_day ON sessions(day)',
  '''CREATE TABLE moods(
    day TEXT PRIMARY KEY,
    mood TEXT NOT NULL)''',
  '''CREATE TABLE phrases(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    text TEXT NOT NULL)''',
  // Every gain and purchase is a row, and the balance is their sum. The unique
  // pair means one task, session, day or item can only ever count once.
  '''CREATE TABLE points(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    at INTEGER NOT NULL,
    amount INTEGER NOT NULL,
    reason TEXT NOT NULL,
    ref TEXT NOT NULL,
    UNIQUE(reason, ref))''',
  '''CREATE TABLE unlocked_items(
    item_id TEXT PRIMARY KEY,
    unlocked_at INTEGER NOT NULL)''',
  '''CREATE TABLE settings(
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL)''',
];

class Subject {
  const Subject(this.id, this.name);
  final int id;
  final String name;
}

class StudyTask {
  const StudyTask(this.id, this.title, this.subjectId, this.done);
  final int id;
  final String title;
  final int? subjectId;
  final bool done;
}

class OwnPhrase {
  const OwnPhrase(this.id, this.text);
  final int id;
  final String text;
}

class AppDatabase {
  AppDatabase._(this._db);
  final Database _db;

  static Future<AppDatabase> open(String path, {DatabaseFactory? factory}) async {
    final db = await (factory ?? databaseFactory).openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) async {
          final batch = db.batch();
          _schema.forEach(batch.execute);
          for (final s in ['Math', 'English', 'Science', 'History']) {
            batch.insert('subjects', {'name': s});
          }
          await batch.commit(noResult: true);
        },
      ),
    );
    return AppDatabase._(db);
  }

  Future<void> close() => _db.close();

  // Subjects
  Future<List<Subject>> subjects() async => [
    for (final r in await _db.query('subjects', orderBy: 'id')) Subject(r['id']! as int, r['name']! as String),
  ];
  Future<int> addSubject(String name) => _db.insert('subjects', {'name': name});
  Future<void> renameSubject(int id, String name) =>
      _db.update('subjects', {'name': name}, where: 'id = ?', whereArgs: [id]);
  Future<void> deleteSubject(int id) => _db.delete('subjects', where: 'id = ?', whereArgs: [id]);

  // Tasks
  Future<List<StudyTask>> tasks(String day) async => [
    for (final r in await _db.query('tasks', where: 'day = ?', whereArgs: [day], orderBy: 'id'))
      StudyTask(r['id']! as int, r['title']! as String, r['subject_id'] as int?, r['done'] == 1),
  ];
  Future<int> addTask(String day, String title, int? subjectId, {int? id, bool done = false}) =>
      _db.insert('tasks', {'id': ?id, 'day': day, 'title': title, 'subject_id': subjectId, 'done': done ? 1 : 0});
  Future<void> editTask(int id, String title, int? subjectId) =>
      _db.update('tasks', {'title': title, 'subject_id': subjectId}, where: 'id = ?', whereArgs: [id]);
  Future<void> deleteTask(int id) => _db.delete('tasks', where: 'id = ?', whereArgs: [id]);

  /// Returns the points earned: none the second time a task is ticked.
  Future<int> setTaskDone(int id, bool done, DateTime now) => _db.transaction((t) async {
    await t.update('tasks', {'done': done ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
    return done ? _earn(t, now, pointsPerTask, 'task', '$id') : 0;
  });

  // Study sessions
  /// Saves a session and returns its points, and the daily bonus if this
  /// session was the one that earned it.
  Future<({int study, int bonus})> addSession({
    required DateTime start,
    required DateTime end,
    required Duration studied,
    required Duration inWindow,
    required int? subjectId,
  }) => _db.transaction((t) async {
    final day = dayKey(start);
    final id = await t.insert('sessions', {
      'day': day,
      'started_at': start.millisecondsSinceEpoch,
      'ended_at': end.millisecondsSinceEpoch,
      'seconds': studied.inSeconds,
      'window_seconds': inWindow.inSeconds,
      'subject_id': subjectId,
    });
    final study = await _earn(t, end, studyPoints(studied), 'study', '$id');
    final sum = await t.rawQuery('SELECT SUM(window_seconds) s FROM sessions WHERE day = ?', [day]);
    var bonus = 0;
    if ((sum.first['s'] as int? ?? 0) >= windowMinutes * 60) {
      final rows = await t.query('points', columns: ['ref'], where: "reason = 'window'");
      final days = {for (final r in rows) r['ref']! as String};
      bonus = await _earn(t, end, dailyBonus(daysInARowBefore(start, days)), 'window', day);
    }
    return (study: study, bonus: bonus);
  });

  Future<Duration> studiedOn(String day) async {
    final r = await _db.rawQuery('SELECT SUM(seconds) s FROM sessions WHERE day = ?', [day]);
    return Duration(seconds: r.first['s'] as int? ?? 0);
  }

  // Points and the shop
  Future<int> _earn(Transaction t, DateTime now, int amount, String reason, String ref) async {
    if (amount == 0) return 0;
    final row = await t.insert('points', {
      'at': now.millisecondsSinceEpoch,
      'amount': amount,
      'reason': reason,
      'ref': ref,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    return row == 0 ? 0 : amount;
  }

  Future<int> balance([DatabaseExecutor? on]) async {
    final r = await (on ?? _db).rawQuery('SELECT SUM(amount) s FROM points');
    return r.first['s'] as int? ?? 0;
  }

  Future<Set<String>> unlocked() async => {
    for (final i in shopItems)
      if (i.price == 0) i.id,
    for (final r in await _db.query('unlocked_items')) r['item_id']! as String,
  };

  /// Gives back, once, the points spent on items that have become free.
  Future<void> refundFreed(DateTime now) => _db.transaction((t) async {
    for (final r in await t.query('points', where: "reason = 'shop'")) {
      final id = r['ref']! as String;
      if (shopItems.any((i) => i.id == id && i.price == 0)) await _earn(t, now, -(r['amount']! as int), 'refund', id);
    }
  });

  /// False when there aren't enough points.
  Future<bool> buy(ShopItem item, DateTime now) => _db.transaction((t) async {
    final owned = await t.query('unlocked_items', where: 'item_id = ?', whereArgs: [item.id]);
    if (owned.isNotEmpty || item.price == 0) return true;
    if (await balance(t) < item.price) return false;
    await _earn(t, now, -item.price, 'shop', item.id);
    await t.insert('unlocked_items', {'item_id': item.id, 'unlocked_at': now.millisecondsSinceEpoch});
    return true;
  });

  // Moods: one a day, and the first answer stands.
  Future<Mood?> mood(String day) async {
    final r = await _db.query('moods', where: 'day = ?', whereArgs: [day]);
    return r.isEmpty ? null : Mood.values.asNameMap()[r.first['mood']];
  }

  Future<void> setMood(String day, Mood mood) =>
      _db.insert('moods', {'day': day, 'mood': mood.name}, conflictAlgorithm: ConflictAlgorithm.ignore);

  // Her own phrases
  Future<List<OwnPhrase>> phrases() async => [
    for (final r in await _db.query('phrases', orderBy: 'id')) OwnPhrase(r['id']! as int, r['text']! as String),
  ];
  Future<void> savePhrase(int? id, String text) => id == null
      ? _db.insert('phrases', {'text': text})
      : _db.update('phrases', {'text': text}, where: 'id = ?', whereArgs: [id]);
  Future<void> deletePhrase(int id) => _db.delete('phrases', where: 'id = ?', whereArgs: [id]);

  // Settings
  Future<Map<String, String>> settings() async => {
    for (final r in await _db.query('settings')) r['key']! as String: r['value']! as String,
  };
  Future<void> setSetting(String key, String value) =>
      _db.insert('settings', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);
}
