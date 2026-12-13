import 'package:flutter_test/flutter_test.dart';
import 'package:nibras_al_muslim/engine/prayer_calc.dart';

// محرك المواقيت السنية: مقارنة تقريبية مع جدول منشور لبغداد بطريقة أم القرى (±3 دقائق)
// المصدر للمقارنة فقط: timesprayer.com لتاريخ 24-08-2026 (التوقيت المحلي +3)
// التحقق النهائي يكون مع جدول رسمي قبل النشر (ROADMAP).
void main() {
  test('أم القرى – بغداد 2026-08-24', () {
    const e = SunniEngine(SunniMethod('ummAlQura', 18.5, ishaMinutes: 90));
    final t = e.compute(DateTime(2026, 8, 24), 33.3152, 44.3661);
    String hm(DateTime? d) {
      final l = d!.toUtc().add(const Duration(hours: 3));
      return '${l.hour}:${l.minute.toString().padLeft(2, '0')}';
    }
    int min(DateTime? d) {
      final l = d!.toUtc().add(const Duration(hours: 3));
      return l.hour * 60 + l.minute;
    }
    final expect0 = {'fajr': 4 * 60, 'sunrise': 5 * 60 + 31, 'dhuhr': 12 * 60 + 5,
      'asr': 15 * 60 + 44, 'maghrib': 18 * 60 + 38, 'isha': 20 * 60 + 8};
    for (final e in expect0.entries) {
      expect((min(t[e.key]) - e.value).abs(), lessThanOrEqualTo(3), reason: '${e.key} ${hm(t[e.key])}');
    }
  });

  // مواقيت موقع ديوان الوقف السني الرسمي (dws.gov.iq) لبغداد منتصف كانون الأول 2026:
  // الفجر 5:29، الشروق 6:57، الظهر 12:02، العصر 2:41، المغرب 4:59، العشاء 6:20 (±1 دقيقة لاختلاف اليوم والإحداثيات)
  test('ديوان الوقف السني – بغداد 2026-12-13', () {
    final m = SunniMethod.byId('iraqWaqf');
    final t = SunniEngine(m).compute(DateTime(2026, 12, 13), 33.3152, 44.3661);
    int min(DateTime? d) {
      final l = d!.toUtc().add(const Duration(hours: 3));
      return l.hour * 60 + l.minute;
    }
    final official = {'fajr': 5 * 60 + 29, 'sunrise': 6 * 60 + 57, 'dhuhr': 12 * 60 + 2,
      'asr': 14 * 60 + 41, 'maghrib': 16 * 60 + 59, 'isha': 18 * 60 + 20};
    for (final e in official.entries) {
      expect((min(t[e.key]) - e.value).abs(), lessThanOrEqualTo(1), reason: e.key);
    }
    expect(SunniMethod.all.first.id, 'iraqWaqf');
    expect(PrayerCalc.instance.method, 'iraqWaqf');
  });

  test('الحنفي يؤخر العصر، والجعفري افتراضي', () {
    final a = const SunniEngine(SunniMethod('mwl', 18, ishaAngle: 17)).compute(DateTime(2026, 8, 24), 33.3, 44.4);
    final b = const SunniEngine(SunniMethod('mwl', 18, ishaAngle: 17), hanafiAsr: true).compute(DateTime(2026, 8, 24), 33.3, 44.4);
    expect(b.asr!.isAfter(a.asr!), isTrue);
    expect(PrayerCalc.instance.sunni, isFalse);
    expect(PrayerCalc.instance.prayers, ['fajr', 'dhuhr', 'maghrib']);
  });
}
