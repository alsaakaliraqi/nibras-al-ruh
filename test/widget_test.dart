import 'package:flutter_test/flutter_test.dart';
import 'package:nibras_al_muslim/engine/sistani_times.dart';

// مطابقة المحرك مع جدول مركز البحوث الفلكية (nojumi.org) - ذي قار، 8/12/2026، توقيت +3
void main() {
  const lat = 31.0405, lng = 46.2280;
  final t = const SistaniEngine().compute(DateTime(2026, 12, 8), lat, lng);

  int localMinutes(DateTime? d) {
    final u = d!.toUtc().add(const Duration(hours: 3));
    return u.hour * 60 + u.minute + (u.second >= 30 ? 1 : 0);
  }

  void near(String name, DateTime? actual, int h, int m) {
    final diff = (localMinutes(actual) - (h * 60 + m)).abs();
    expect(diff <= 1, isTrue, reason: '$name: فرق $diff دقيقة');
  }

  test('أوقات ذي قار ضمن ±1 دقيقة من الجدول الرسمي', () {
    near('الفجر', t.fajr, 5, 16);
    near('الشروق', t.sunrise, 6, 41);
    near('الظهر', t.dhuhr, 11, 48);
    near('الغروب', t.sunset, 16, 53);
    near('المغرب', t.maghrib, 17, 8);
    near('منتصف الليل', t.midnight, 23, 4);
  });

  test('القبلة لذي قار قريبة من 212.32°', () {
    expect((SistaniEngine.qibla(lat, lng) - 212.32).abs() < 0.5, isTrue);
  });
}
