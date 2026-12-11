import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nibras_al_muslim/services/prayer_notifications.dart';

// الأذان الكامل: أندرويد يستخدم قنوات جديدة بالملف الكامل، وiOS لا يشغّل المقطع القصير والتطبيق مفتوح
void main() {
  test('قنوات أندرويد الجديدة بالأذان الكامل، والملفات كاملة وليست مقطع 29 ثانية', () {
    for (final s in PrayerNotifications.sounds.where((s) => s != 'default')) {
      final d = PrayerNotifications.detailsFor(s);
      expect(d.android!.channelId, 'prayer_adhan_full_$s');
      expect(d.iOS!.presentSound, isFalse);
      expect(d.iOS!.sound, 'adhan_$s.wav');
      final raw = File('android/app/src/main/res/raw/adhan_$s.m4a');
      final full = File('assets/audio/adhan_$s.m4a');
      expect(raw.lengthSync(), full.lengthSync());
    }
  });
}
