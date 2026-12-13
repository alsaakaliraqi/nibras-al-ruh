import 'package:flutter_test/flutter_test.dart';
import 'package:nibras_al_muslim/data/hijri_calendar.dart';
import 'package:nibras_al_muslim/data/hijri_offset.dart';
import 'package:nibras_al_muslim/l10n/strings.dart';
import 'package:shared_preferences/shared_preferences.dart';

// تعديل التاريخ الهجري: يزيح بدايات الأشهر ويبقى ثابتاً، و«مطابق» يحسم الشهر الحالي
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await HijriOffset.instance.load();
  });

  test('التعديل يزيح التاريخ الهجري بالأيام ومحصور بين −3 و+3', () async {
    final base = await HijriCalendar.load();
    final rajab = base.months.firstWhere((m) => m.month == 7).start;
    expect(base.toHijri(rajab)!.day, 1);

    await HijriOffset.instance.set(1);
    final plus = await HijriCalendar.load();
    // بداية رجب تتأخر يوم: نفس اليوم يصير آخر يوم من جمادى الآخرة
    expect(plus.toHijri(rajab)!.month, 6);
    expect(plus.toHijri(rajab.add(const Duration(days: 1)))!.day, 1);

    await HijriOffset.instance.set(-2);
    final minus = await HijriCalendar.load();
    expect(minus.toHijri(rajab)!.day, 3);

    await HijriOffset.instance.set(9);
    expect(HijriOffset.instance.value, HijriOffset.max);
    await HijriOffset.instance.set(-9);
    expect(HijriOffset.instance.value, HijriOffset.min);
  });

  test('التعديل محفوظ ولا يتصفّر', () async {
    await HijriOffset.instance.set(2);
    await HijriOffset.instance.load();
    expect(HijriOffset.instance.value, 2);
  });

  test('«متوقع»: الأشهر الماضية محسومة، والحالي بعد الجواب، والجاية تبقى متوقعة', () async {
    bool st(int m) => HijriOffset.instance.settled(1448, m, todayYear: 1448, todayMonth: 7);
    expect(st(6), isTrue);
    expect(st(7), isFalse);
    expect(st(8), isFalse);
    await HijriOffset.instance.ack(1448, 7);
    expect(st(7), isTrue);
    expect(st(8), isFalse);
    expect(HijriOffset.instance.settled(1447, 12, todayYear: 1448, todayMonth: 1), isTrue);
  });

  test('نصوص التعديل بكل اللغات', () {
    for (final p in packs.values) {
      for (final k in ['hijriAdj', 'hijriAdjNone', 'hijriAdjDays', 'hijriAdjReset', 'hijriAdjHint',
          'hijriMonthStart', 'hijriMatch', 'hijriMatched']) {
        expect(p.strings[k], isNotNull, reason: k);
      }
    }
  });
}
