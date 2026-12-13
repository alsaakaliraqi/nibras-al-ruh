// تنبيهات أوقات الصلاة: محلية بالكامل على الجهاز، بدون إنترنت وبدون أي سيرفر.
// نجدول 7 أيام قدام: أذان + تذكير تعقيب لثلاثة أوقات = 42 تنبيهاً كحد أقصى
// (iOS يسمح بـ 64 تنبيهاً مجدولاً) ونعيد الجدولة كل ما ينفتح التطبيق.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../engine/prayer_calc.dart';
import '../l10n/strings.dart';
import 'adhan_player.dart';

class PrayerNotifications {
  PrayerNotifications._();
  static final instance = PrayerNotifications._();

  /// صلوات الأذان حسب المذهب المختار (جعفري: 3، سني: 5)
  static List<String> get prayers => PrayerCalc.instance.prayers;

  /// أصوات الأذان المتاحة: default = صوت تنبيه الجهاز
  static const sounds = ['alawi', 'mousawi', 'razawi', 'makki', 'default'];

  Future<String> sound() async =>
      (await SharedPreferences.getInstance()).getString('adhan_sound') ?? 'alawi';

  Future<void> setSound(String id, String lang) async {
    await (await SharedPreferences.getInstance()).setString('adhan_sound', id);
    await reschedule(lang);
  }

  /// على أندرويد صوت القناة ثابت بعد إنشائها، فلكل صوت قناة مستقلة.
  /// قنوات «full» تستخدم الأذان الكامل (القنوات القديمة كانت بمقطع 29 ثانية).
  /// على iOS صوت الإشعار محدود بـ30 ثانية؛ وإذا التطبيق مفتوح لا نشغّل المقطع لأن AdhanPlayer يشغّل الأذان كاملاً.
  static NotificationDetails detailsFor(String sound) {
    if (sound == 'default') {
      return const NotificationDetails(
        android: AndroidNotificationDetails('prayer_times', 'Prayer times',
            importance: Importance.high, priority: Priority.high),
        iOS: DarwinNotificationDetails(presentSound: true, presentAlert: true),
      );
    }
    return NotificationDetails(
      android: AndroidNotificationDetails('prayer_adhan_full_$sound', 'Adhan ($sound)',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          sound: RawResourceAndroidNotificationSound('adhan_$sound')),
      iOS: DarwinNotificationDetails(
          presentSound: false, presentAlert: true, sound: 'adhan_$sound.wav'),
    );
  }
  static const _daysAhead = 7;

  /// خيارات تأخير تذكير التعقيب بعد الأذان (بالدقائق)
  static const taqibDelays = [10, 15, 20, 30];

  /// عند الضغط على إشعار تعقيب: قسم التعقيب المطلوب فتحه (fajr/dhuhr/maghrib)
  final ValueNotifier<String?> openTaqib = ValueNotifier(null);

  void _onTap(NotificationResponse r) {
    final p = r.payload;
    if (p != null && p.startsWith('taqib:')) openTaqib.value = p.substring(6);
    if (p != null && p.startsWith('adhan:')) AdhanPlayer.instance.onNotificationTap(p.substring(6));
  }

  Future<bool> taqibEnabled() async =>
      (await SharedPreferences.getInstance()).getBool('taqib_on') ?? false;

  Future<int> taqibDelay() async =>
      (await SharedPreferences.getInstance()).getInt('taqib_delay') ?? 15;

  Future<void> setTaqib(bool on, String lang) async {
    await (await SharedPreferences.getInstance()).setBool('taqib_on', on);
    await reschedule(lang);
  }

  Future<void> setTaqibDelay(int minutes, String lang) async {
    await (await SharedPreferences.getInstance()).setInt('taqib_delay', minutes);
    await reschedule(lang);
  }

  /// تذكير التعقيب: إشعار هادئ بلا صوت أذان
  static const _taqibDetails = NotificationDetails(
    android: AndroidNotificationDetails('taqibat', 'Taqibat',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        playSound: false),
    iOS: DarwinNotificationDetails(presentAlert: true, presentSound: false),
  );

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
      onDidReceiveNotificationResponse: _onTap,
    );
    // إذا انفتح التطبيق بالضغط على إشعار وهو مسدود
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final r = launch?.notificationResponse;
    if ((launch?.didNotificationLaunchApp ?? false) && r != null) _onTap(r);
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
    unawaited(AdhanPlayer.instance.armForeground());
    await _plugin.cancelAll();
    final p = await SharedPreferences.getInstance();
    final lat = p.getDouble('last_lat'), lng = p.getDouble('last_lng');
    if (lat == null || lng == null) return;
    final enabled = [for (final pr in prayers) if (p.getBool('notif_$pr') ?? false) pr];
    final taqibOn = p.getBool('taqib_on') ?? false;
    final taqibAfter = Duration(minutes: p.getInt('taqib_delay') ?? 15);
    if (enabled.isEmpty && !taqibOn) return;

    var mode = AndroidScheduleMode.exactAllowWhileIdle;
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (!(await android?.canScheduleExactNotifications() ?? false)) {
        mode = AndroidScheduleMode.inexactAllowWhileIdle;
      }
    }

    final s = S(lang);
    final calc = PrayerCalc.instance;
    final now = DateTime.now();
    final details = detailsFor(p.getString('adhan_sound') ?? 'alawi');

    for (var d = 0; d < _daysAhead; d++) {
      final t = calc.compute(now.add(Duration(days: d)), lat, lng);
      for (var i = 0; i < prayers.length; i++) {
        final pr = prayers[i];
        final at = t[pr];
        if (at == null) continue;
        // تذكير التعقيب (للفجر والظهر والمغرب فقط، حيث وردت التعقيبات) بعد الأذان بالمدة المختارة (الظهر يجمع العصر، والمغرب يجمع العشاء)
        final tq = at.add(taqibAfter);
        if (taqibOn && tq.isAfter(now) && const ['fajr', 'dhuhr', 'maghrib'].contains(pr)) {
          final name = switch (pr) {
            'dhuhr' => s.t('dhuhrAsr'),
            'maghrib' => s.t('maghribIsha'),
            _ => s.t('tq_$pr'),
          };
          await _plugin.zonedSchedule(
            id: d * 10 + 5 + i,
            scheduledDate: tz.TZDateTime.from(tq.toUtc(), tz.UTC),
            notificationDetails: _taqibDetails,
            androidScheduleMode: mode,
            title: s.t('taqibNotifTitle', n: name),
            body: s.t('taqibNotifBody'),
            payload: 'taqib:$pr',
          );
        }
        if (!enabled.contains(pr) || !at.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          id: d * 10 + i,
          scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
          notificationDetails: details,
          androidScheduleMode: mode,
          title: s.t('notifTitle', n: s.t(pr)),
          body: s.t('notifBody'),
          payload: 'adhan:$pr',
        );
      }
    }
  }
}
