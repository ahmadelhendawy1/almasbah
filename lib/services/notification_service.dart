/// Notification Service
/// Daily azkar reminders, salawat voice reminders and prayer-time alerts.
///
/// v2 fixes:
///  * device timezone is now set (before, every reminder fired in UTC = 2h late in Egypt)
///  * exact-alarm permission is checked; falls back to inexact alarms instead of failing silently
///  * turning a reminder off now cancels it
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'native_bridge.dart';

class NotificationIds {
  static const int morning = 1;
  static const int evening = 2;
  static const int daily = 3;
  static const int sleep = 4;
  static const int salawatStart = 100; // 100..199
  static const int salawatEnd = 199;
  static const int prayerStart = 2000; // 2000..2299
  static const int prayerEnd = 2299;
  static const int test = 99;
}

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// Payloads of tapped notifications (e.g. "category:morning").
  final StreamController<String> _tapController =
      StreamController<String>.broadcast();
  Stream<String> get onTap => _tapController.stream;
  String? launchPayload;

  bool _initialized = false;
  bool _exactAllowed = true;

  static const String _iconName = 'ic_stat_tasbih';

  static const Map<String, String> salawatVoices = {
    'salawat_1': 'الصوت ١',
    'salawat_2': 'الصوت ٢',
    'salawat_3': 'الصوت ٣',
    'salawat_4': 'الصوت ٤',
  };

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    // ---- timezone (the v1 bug: tz.local stayed UTC) ----
    tzdata.initializeTimeZones();
    final zone = await NativeBridge.getTimeZone();
    if (zone != null) {
      try {
        tz.setLocalLocation(tz.getLocation(zone));
      } catch (_) {
        try {
          tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
        } catch (_) {}
      }
    }

    const android = AndroidInitializationSettings(_iconName);
    await _plugin.initialize(
      const InitializationSettings(android: android),
      onDidReceiveNotificationResponse: (resp) {
        final p = resp.payload;
        if (p != null && p.isNotEmpty) _tapController.add(p);
      },
    );

    try {
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        launchPayload = launch!.notificationResponse?.payload;
      }
    } catch (_) {}

    await _createChannels();

    try {
      await _android?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('notification permission: $e');
    }
    await refreshExactPermission();
  }

  Future<void> _createChannels() async {
    final a = _android;
    if (a == null) return;
    await a.createNotificationChannel(const AndroidNotificationChannel(
      'azkar_reminders',
      'تذكير الأذكار',
      description: 'أذكار الصباح والمساء والنوم وبعد الصلاة',
      importance: Importance.high,
    ));
    await a.createNotificationChannel(const AndroidNotificationChannel(
      'prayer_alerts',
      'مواقيت الصلاة',
      description: 'تنبيه بدخول وقت الصلاة وقبلها',
      importance: Importance.max,
    ));
    for (final key in salawatVoices.keys) {
      await a.createNotificationChannel(AndroidNotificationChannel(
        'salawat_$key',
        'صلِّ على محمد ﷺ (${salawatVoices[key]})',
        description: 'تذكير صوتي بالصلاة على النبي ﷺ',
        importance: Importance.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(key),
      ));
    }
    await a.createNotificationChannel(const AndroidNotificationChannel(
      'salawat_silent',
      'صلِّ على محمد ﷺ (بدون صوت)',
      description: 'تذكير صامت بالصلاة على النبي ﷺ',
      importance: Importance.defaultImportance,
      playSound: false,
    ));
  }

  // ---------------------------------------------------------------- permissions
  Future<bool> refreshExactPermission() async {
    try {
      _exactAllowed = await _android?.canScheduleExactNotifications() ?? true;
    } catch (_) {
      _exactAllowed = true;
    }
    return _exactAllowed;
  }

  bool get exactAllowed => _exactAllowed;

  Future<void> requestExactPermission() async {
    try {
      await _android?.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('exact alarm permission: $e');
    }
    await refreshExactPermission();
  }

  Future<bool> notificationsEnabled() async {
    try {
      return await _android?.areNotificationsEnabled() ?? true;
    } catch (_) {
      return true;
    }
  }

  // ---------------------------------------------------------------- core
  AndroidScheduleMode get _mode => _exactAllowed
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime when,
    required NotificationDetails details,
    DateTimeComponents? repeat,
    String? payload,
  }) async {
    Future<void> run(AndroidScheduleMode mode) => _plugin.zonedSchedule(
          id,
          title,
          body,
          when,
          details,
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: repeat,
          payload: payload,
        );
    try {
      await run(_mode);
    } on PlatformException catch (e) {
      // exact alarms not permitted on Android 12+/14 -> fall back to inexact
      debugPrint('exact schedule failed ($e) -> inexact');
      _exactAllowed = false;
      try {
        await run(AndroidScheduleMode.inexactAllowWhileIdle);
      } catch (e2) {
        debugPrint('schedule failed: $e2');
      }
    } catch (e) {
      debugPrint('schedule failed: $e');
    }
  }

  NotificationDetails _azkarDetails() => const NotificationDetails(
        android: AndroidNotificationDetails(
          'azkar_reminders',
          'تذكير الأذكار',
          channelDescription: 'أذكار الصباح والمساء والنوم وبعد الصلاة',
          importance: Importance.high,
          priority: Priority.high,
          icon: _iconName,
        ),
      );

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var d = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!d.isAfter(now)) d = d.add(const Duration(days: 1));
    return d;
  }

  Future<void> showInstantNotification(String title, String body) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'azkar_reminders',
        'تذكير الأذكار',
        importance: Importance.max,
        priority: Priority.max,
        icon: _iconName,
      ),
    );
    try {
      await _plugin.show(NotificationIds.test, title, body, details);
    } catch (e) {
      debugPrint('Error showing notification: $e');
    }
  }

  /// Fires a salawat notification right now with the chosen voice (preview).
  Future<void> showSalawatNow(String voice) async {
    try {
      await _plugin.show(
        NotificationIds.test,
        'صلِّ على محمد ﷺ',
        'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
        _salawatDetails(voice),
        payload: 'zikr:6',
      );
    } catch (e) {
      debugPrint('salawat preview failed: $e');
    }
  }

  // ---------------------------------------------------------------- daily azkar
  Future<void> scheduleDaily(int id, String title, String body, int hour,
      int minute, {String? payload}) async {
    await _plugin.cancel(id);
    await _schedule(
      id: id,
      title: title,
      body: body,
      when: _nextInstanceOfTime(hour, minute),
      details: _azkarDetails(),
      repeat: DateTimeComponents.time,
      payload: payload,
    );
  }

  Future<void> cancel(int id) => _plugin.cancel(id);

  // ---------------------------------------------------------------- salawat
  NotificationDetails _salawatDetails(String voice) {
    if (voice == 'silent') {
      return const NotificationDetails(
        android: AndroidNotificationDetails(
          'salawat_silent',
          'صلِّ على محمد ﷺ (بدون صوت)',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          playSound: false,
          icon: _iconName,
          timeoutAfter: 60000,
        ),
      );
    }
    final v = salawatVoices.containsKey(voice) ? voice : 'salawat_1';
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'salawat_$v',
        'صلِّ على محمد ﷺ (${salawatVoices[v]})',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(v),
        icon: _iconName,
        timeoutAfter: 60000,
      ),
    );
  }

  /// Schedules daily-repeating salawat reminders every [intervalMinutes]
  /// between [startHour] and [endHour] (local time).
  Future<void> scheduleSalawat({
    required bool enabled,
    required int intervalMinutes,
    required int startHour,
    required int endHour,
    required String voice,
  }) async {
    await _cancelRange(NotificationIds.salawatStart, NotificationIds.salawatEnd);
    if (!enabled) return;

    const bodies = [
      'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
      'مَنْ صَلَّى عَلَيَّ صَلَاةً صَلَّى اللَّهُ عَلَيْهِ بِهَا عَشْرًا',
      'صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ',
      'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ',
    ];

    final int interval = intervalMinutes.clamp(15, 24 * 60).toInt();
    final startMin = startHour * 60;
    var endMin = endHour * 60;
    if (endMin <= startMin) endMin += 24 * 60; // window crosses midnight

    var id = NotificationIds.salawatStart;
    var i = 0;
    for (var m = startMin; m <= endMin && id <= NotificationIds.salawatEnd; m += interval) {
      final mm = m % (24 * 60);
      await _schedule(
        id: id,
        title: 'صلِّ على محمد ﷺ',
        body: bodies[i % bodies.length],
        when: _nextInstanceOfTime(mm ~/ 60, mm % 60),
        details: _salawatDetails(voice),
        repeat: DateTimeComponents.time,
        payload: 'zikr:6',
      );
      id++;
      i++;
    }
  }

  // ---------------------------------------------------------------- prayer
  /// [days] = list of days; each day = five prayer DateTimes (local).
  Future<void> schedulePrayers({
    required List<List<DateTime>> days,
    required List<String> names,
    required bool atTime,
    required int beforeMinutes, // 0 = off
    required bool afterAzkar,
    required String cityName,
  }) async {
    await _cancelRange(NotificationIds.prayerStart, NotificationIds.prayerEnd);
    if (!atTime && beforeMinutes == 0 && !afterAzkar) return;

    const prayerDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        'prayer_alerts',
        'مواقيت الصلاة',
        importance: Importance.max,
        priority: Priority.max,
        icon: _iconName,
      ),
    );

    final now = DateTime.now();
    for (var d = 0; d < days.length && d < 14; d++) {
      for (var p = 0; p < days[d].length && p < 5; p++) {
        final t = days[d][p];
        final base = NotificationIds.prayerStart + d * 20 + p;
        if (atTime && t.isAfter(now)) {
          await _schedule(
            id: base,
            title: 'حان الآن موعد صلاة ${names[p]}',
            body: '${names[p]} - $cityName • «أَرِحْنَا بِهَا يَا بِلَالُ»',
            when: tz.TZDateTime.from(t, tz.local),
            details: prayerDetails,
            payload: 'tab:prayer',
          );
        }
        if (beforeMinutes > 0) {
          final b = t.subtract(Duration(minutes: beforeMinutes));
          if (b.isAfter(now)) {
            await _schedule(
              id: base + 5,
              title: 'باقي $beforeMinutes دقيقة على ${names[p]}',
              body: 'استعد للصلاة وجدّد وضوءك 💧',
              when: tz.TZDateTime.from(b, tz.local),
              details: prayerDetails,
              payload: 'tab:prayer',
            );
          }
        }
        if (afterAzkar) {
          final a = t.add(const Duration(minutes: 20));
          if (a.isAfter(now)) {
            await _schedule(
              id: base + 10,
              title: 'أذكار بعد صلاة ${names[p]}',
              body: 'سبّح ٣٣ واحمد ٣٣ وكبّر ٣٣ تُغفر خطاياك وإن كانت مثل زبد البحر',
              when: tz.TZDateTime.from(a, tz.local),
              details: _azkarDetails(),
              payload: 'category:prayer',
            );
          }
        }
      }
    }
  }

  Future<void> _cancelRange(int from, int to) async {
    try {
      final pending = await _plugin.pendingNotificationRequests();
      for (final p in pending) {
        if (p.id >= from && p.id <= to) await _plugin.cancel(p.id);
      }
    } catch (e) {
      // fallback: cancel blindly
      for (var i = from; i <= to; i++) {
        await _plugin.cancel(i);
      }
    }
  }

  Future<int> pendingCount() async {
    try {
      return (await _plugin.pendingNotificationRequests()).length;
    } catch (_) {
      return -1;
    }
  }
}
