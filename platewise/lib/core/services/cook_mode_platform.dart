import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:wakelock_plus/wakelock_plus.dart';

/// Device features cook mode uses: keeping the screen on and timer alerts.
/// Behind a provider so widget tests can replace the plugins.
abstract class CookModePlatform {
  Future<void> keepScreenOn(bool on);

  /// Shows a notification [after] the given time, even when the app is in the
  /// background. Asks for notification permission the first time.
  Future<void> scheduleAlert(int id, Duration after,
      {required String title, required String body, required String channel});

  /// Shows a notification now (a timer ended while cook mode is open).
  Future<void> alertNow(int id,
      {required String title, required String body, required String channel});

  Future<void> cancelAlert(int id);
}

final cookModePlatformProvider =
    Provider<CookModePlatform>((_) => PluginCookModePlatform());

class PluginCookModePlatform implements CookModePlatform {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<bool>? _ready;

  @override
  Future<void> keepScreenOn(bool on) => _quietly(() => WakelockPlus.toggle(enable: on));

  Future<bool> _init() async {
    tzdata.initializeTimeZones();
    final ok = await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Permission is asked when the first timer starts, not at launch.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, sound: true);
    return ok ?? false;
  }

  Future<bool> get _ensureReady => _ready ??= _init().catchError((Object e) {
        debugPrint('Cook mode notifications unavailable: $e');
        return false;
      });

  NotificationDetails _details(String channel) => NotificationDetails(
        android: AndroidNotificationDetails(
          'cook_timers',
          channel,
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.alarm,
        ),
        iOS: const DarwinNotificationDetails(presentSound: true),
      );

  @override
  Future<void> scheduleAlert(int id, Duration after,
      {required String title,
      required String body,
      required String channel}) async {
    if (!await _ensureReady) return;
    await _quietly(() => _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: tz.TZDateTime.now(tz.UTC).add(after),
          notificationDetails: _details(channel),
          // Exact alarms need a special permission (and Play review). While
          // cook mode is open the in-app timer alerts on time; this is the
          // fallback for when the app is in the background.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        ));
  }

  @override
  Future<void> alertNow(int id,
      {required String title,
      required String body,
      required String channel}) async {
    if (!await _ensureReady) return;
    await _quietly(() => _plugin.show(
        id: id, title: title, body: body, notificationDetails: _details(channel)));
  }

  @override
  Future<void> cancelAlert(int id) async {
    if (_ready == null) return;
    await _quietly(() => _plugin.cancel(id: id));
  }

  /// Timers and the screen lock are conveniences: a platform that lacks them
  /// must not break cook mode.
  static Future<void> _quietly(Future<void> Function() f) async {
    try {
      await f();
    } on PlatformException catch (e) {
      debugPrint('Cook mode platform call failed: $e');
    } on MissingPluginException catch (e) {
      debugPrint('Cook mode platform call failed: $e');
    }
  }
}
