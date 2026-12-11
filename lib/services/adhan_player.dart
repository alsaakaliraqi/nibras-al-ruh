// تشغيل الأذان الكامل داخل التطبيق.
// iOS يحدّ صوت الإشعار بـ30 ثانية، فالإشعار يشغّل مقطعاً قصيراً، والأذان الكامل يشتغل:
//  - عند الضغط على إشعار الأذان (ينفتح التطبيق ويكمّل الأذان)
//  - تلقائياً إذا كان التطبيق مفتوحاً وقت الأذان
// على أندرويد صوت الإشعار نفسه هو الأذان الكامل، فلا نشغّله مرة ثانية.

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/sistani_times.dart';
import 'prayer_notifications.dart';

class AdhanPlayer {
  AdhanPlayer._();
  static final instance = AdhanPlayer._();

  /// الصلاة التي يُؤذَّن لها الآن (null = لا يوجد أذان يعمل)
  final ValueNotifier<String?> playing = ValueNotifier(null);

  AudioPlayer? _player;
  Timer? _next;

  static bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  /// يشغّل الأذان الكامل بصوت المؤذن المختار. صوت «تنبيه الجهاز» ليس له أذان كامل.
  Future<void> play(String prayer) async {
    final sound = await PrayerNotifications.instance.sound();
    if (sound == 'default') return;
    final p = _player ??= AudioPlayer();
    await p.stop();
    await p.setAudioContext(AudioContext(
      iOS: AudioContextIOS(category: AVAudioSessionCategory.playback),
    ));
    playing.value = prayer;
    p.onPlayerComplete.first.then((_) {
      if (playing.value == prayer) playing.value = null;
    });
    await p.play(AssetSource('audio/adhan_$sound.m4a'));
  }

  Future<void> stop() async {
    playing.value = null;
    await _player?.stop();
  }

  /// عند الضغط على إشعار الأذان
  void onNotificationTap(String prayer) {
    if (_ios) play(prayer);
  }

  /// يضبط مؤقتاً لأقرب أذان مفعّل خلال اليوم والغد، ليشتغل كاملاً إذا التطبيق مفتوح (iOS)
  Future<void> armForeground() async {
    _next?.cancel();
    if (!_ios) return;
    final p = await SharedPreferences.getInstance();
    final lat = p.getDouble('last_lat'), lng = p.getDouble('last_lng');
    if (lat == null || lng == null) return;
    final enabled = [
      for (final pr in PrayerNotifications.prayers)
        if (p.getBool('notif_$pr') ?? false) pr
    ];
    if (enabled.isEmpty) return;
    const engine = SistaniEngine();
    final now = DateTime.now();
    String? nextPrayer;
    DateTime? nextAt;
    for (var d = 0; d < 2 && nextAt == null; d++) {
      final t = engine.compute(now.add(Duration(days: d)), lat, lng);
      final times = {'fajr': t.fajr, 'dhuhr': t.dhuhr, 'maghrib': t.maghrib};
      for (final pr in enabled) {
        final at = times[pr];
        if (at == null || !at.isAfter(now)) continue;
        if (nextAt == null || at.isBefore(nextAt)) {
          nextAt = at;
          nextPrayer = pr;
        }
      }
    }
    if (nextAt == null) return;
    _next = Timer(nextAt.difference(now), () {
      play(nextPrayer!);
      armForeground();
    });
  }

  /// التطبيق راح للخلفية: الإشعار يتكفّل بالتنبيه، فنلغي المؤقت
  void disarm() => _next?.cancel();
}
