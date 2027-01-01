import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the timer alive and heard while the app is in the background or the
/// screen is off. Tests use this version, which does nothing.
class Alerts {
  Future<void> setUp() async {}
  Future<void> askPermission() async {}

  /// Shows the running timer as an ongoing notification.
  Future<void> showRunning(DateTime countsFrom, {DateTime? endsAt}) async {}
  Future<void> hideRunning() async {}

  /// Replaces every planned alert with [alerts].
  Future<void> plan(List<({DateTime at, String title, String body})> alerts) async {}
  Future<void> keepScreenOn(bool on) async {}
}

class DeviceAlerts implements Alerts {
  static const _runningId = 1, _firstPlanned = 10, _mostPlanned = 6;
  final _plugin = FlutterLocalNotificationsPlugin();
  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  // A phone can refuse any of this. The timer on screen must carry on.
  Future<void> _try(Future<void> Function() work) async {
    try {
      await work();
    } on Exception catch (e) {
      debugPrint('Notification problem: $e');
    }
  }

  @override
  Future<void> setUp() => _try(
    () => _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('ic_stat_pen')),
    ),
  );

  @override
  Future<void> askPermission() => _try(() async => _android?.requestNotificationsPermission());

  @override
  Future<void> showRunning(DateTime countsFrom, {DateTime? endsAt}) => _try(
    () async => _android?.startForegroundService(
      id: _runningId,
      title: 'Studying together',
      body: endsAt == null ? 'Tap to open your desk' : 'Time left',
      startType: AndroidServiceStartType.startNotSticky,
      foregroundServiceTypes: {AndroidServiceForegroundType.foregroundServiceTypeSpecialUse},
      notificationDetails: AndroidNotificationDetails(
        'running',
        'Study timer',
        channelDescription: 'Shows the timer while you study',
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        onlyAlertOnce: true,
        usesChronometer: true,
        chronometerCountDown: endsAt != null,
        when: (endsAt ?? countsFrom).millisecondsSinceEpoch,
      ),
    ),
  );

  @override
  Future<void> hideRunning() => _try(() async => _android?.stopForegroundService());

  @override
  Future<void> plan(List<({DateTime at, String title, String body})> alerts) => _try(() async {
    for (var i = 0; i < _mostPlanned; i++) {
      await _plugin.cancel(id: _firstPlanned + i);
    }
    for (final (i, a) in alerts.take(_mostPlanned).indexed) {
      await _plugin.zonedSchedule(
        id: _firstPlanned + i,
        title: a.title,
        body: a.body,
        scheduledDate: tz.TZDateTime.from(a.at, tz.UTC),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'breaks',
            'Breaks and finished timers',
            channelDescription: 'A gentle chime when it is time to stop',
            importance: Importance.high,
            priority: Priority.high,
            sound: RawResourceAndroidNotificationSound('chime'),
          ),
        ),
      );
    }
  });

  @override
  Future<void> keepScreenOn(bool on) => _try(() => WakelockPlus.toggle(enable: on));
}
