// تنبيهات أوقات الصلاة: محلية بالكامل على الجهاز، بدون إنترنت وبدون أي سيرفر.
// نجدول 10 أيام قدام (iOS يسمح بحد أقصى 64 تنبيه مجدول) ونعيد الجدولة كل ما ينفتح التطبيق.

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../engine/sistani_times.dart';
import '../l10n/strings.dart';

class PrayerNotifications {
  PrayerNotifications._();
  static final instance = PrayerNotifications._();

  static const prayers = ['fajr', 'dhuhr', 'maghrib'];

  /// أصوات الأذان المتاحة: default = صوت تنبيه الجهاز
  static const sounds = ['alawi', 'mousawi', 'razawi', 'makki', 'default'];

  Future<String> sound() async =>
      (await SharedPreferences.getInstance()).getString('adhan_sound') ?? 'alawi';

  Future<void> setSound(String id, String lang) async {
    await (await SharedPreferences.getInstance()).setString('adhan_sound', id);
    await reschedule(lang);
  }

  /// على أندرويد صوت القناة ثابت بعد إنشائها، فلكل صوت قناة مستقلة
  static NotificationDetails detailsFor(String sound) {
    if (sound == 'default') {
      return const NotificationDetails(
        android: AndroidNotificationDetails('prayer_times', 'Prayer times',
            importance: Importance.high, priority: Priority.high),
        iOS: DarwinNotificationDetails(presentSound: true, presentAlert: true),
      );
    }
    return NotificationDetails(
      android: AndroidNotificationDetails('prayer_adhan_$sound', 'Adhan ($sound)',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          sound: RawResourceAndroidNotificationSound('adhan_$sound')),
      iOS: DarwinNotificationDetails(
          presentSound: true, presentAlert: true, sound: 'adhan_$sound.wav'),
    );
  }
  static const _daysAhead = 10;

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  Future<bool> isEnabled(String prayer) async =>
      (await SharedPreferences.getInstance()).getBool('notif_$prayer') ?? false;

  /// يطلب الإذن من النظام. يرجع false إذا المستخدم رفض.
  Future<bool> requestPermission() async {
    await init();
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(alert: true, sound: true, badge: false) ?? false;
    }
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final ok = await android?.requestNotificationsPermission() ?? true;
    // التنبيه الدقيق بالدقيقة يحتاج إذن خاص على أندرويد 12+، وإذا رُفض نستخدم التنبيه التقريبي
    if (ok && !(await android?.canScheduleExactNotifications() ?? true)) {
      await android?.requestExactAlarmsPermission();
    }
    return ok;
  }

  Future<void> setEnabled(String prayer, bool on, String lang) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('notif_$prayer', on);
    await reschedule(lang);
  }

  Future<void> saveLocation(double lat, double lng) async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble('last_lat', lat);
    await p.setDouble('last_lng', lng);
  }

  /// يمسح كل التنبيهات ويجدولها من جديد حسب الإعدادات وآخر موقع معروف
  Future<void> reschedule(String lang) async {
    await init();
    await _plugin.cancelAll();
    final p = await SharedPreferences.getInstance();
    final lat = p.getDouble('last_lat'), lng = p.getDouble('last_lng');
    if (lat == null || lng == null) return;
    final enabled = [for (final pr in prayers) if (p.getBool('notif_$pr') ?? false) pr];
    if (enabled.isEmpty) return;

    var mode = AndroidScheduleMode.exactAllowWhileIdle;
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (!(await android?.canScheduleExactNotifications() ?? false)) {
        mode = AndroidScheduleMode.inexactAllowWhileIdle;
      }
    }

    final s = S(lang);
    const engine = SistaniEngine();
    final now = DateTime.now();
    final details = detailsFor(p.getString('adhan_sound') ?? 'alawi');

    for (var d = 0; d < _daysAhead; d++) {
      final t = engine.compute(now.add(Duration(days: d)), lat, lng);
      final times = {'fajr': t.fajr, 'dhuhr': t.dhuhr, 'maghrib': t.maghrib};
      for (var i = 0; i < prayers.length; i++) {
        final pr = prayers[i];
        final at = times[pr];
        if (!enabled.contains(pr) || at == null || !at.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          id: d * 10 + i,
          scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
          notificationDetails: details,
          androidScheduleMode: mode,
          title: s.t('notifTitle', n: s.t(pr)),
          body: s.t('notifBody'),
        );
      }
    }
  }
}
