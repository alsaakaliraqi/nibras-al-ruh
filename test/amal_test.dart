import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nibras_al_muslim/data/hijri_calendar.dart';
import 'package:nibras_al_muslim/data/amal.dart';
import 'package:nibras_al_muslim/l10n/locale_controller.dart';
import 'package:nibras_al_muslim/ui/amal_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// يتأكد إن أعمال رجب محمّلة، والتصحيحات المطابقة للمطبوع باقية، والصفحات تنبني بكل اللغات
void main() {
  final rajab = AmalMonth.parse(File('assets/data/amal/amal_07.json').readAsStringSync());

  test('رجب: الليلة الأولى واليوم الأول فيهما أدعية', () {
    expect(rajab.month, 7);
    expect(rajab.days[1]!.night.where((i) => i.isDua), isNotEmpty);
    expect(rajab.days[1]!.day.where((i) => i.isDua), isNotEmpty);
    for (final d in rajab.days.values) {
      for (final i in [...d.night, ...d.day]) {
        expect(i.text.trim(), isNotEmpty);
      }
    }
  });

  test('رجب مكتمل: الأعمال العامة، ليلة ويوم المبعث، وآخر يوم يظهر على آخر أيام الشهر', () {
    expect(rajab.complete, isTrue);
    expect(rajab.general.where((i) => i.isDua).length, greaterThanOrEqualTo(8));
    expect(rajab.days[27]!.night.where((i) => i.isDua), isNotEmpty);
    expect(rajab.days[27]!.day.where((i) => i.isDua), isNotEmpty);
    expect(rajab.forDay(30, 30), isNotNull);
    expect(rajab.forDay(29, 29), isNotNull);
    expect(rajab.forDay(29, 30), isNull);
  });

  test('شعبان مكتمل: المناجاة الشعبانية، ليلة النصف، ودعاء آخر ليلة', () {
    final shaban = AmalMonth.parse(File('assets/data/amal/amal_08.json').readAsStringSync());
    expect(shaban.month, 8);
    expect(shaban.complete, isTrue);
    final general = shaban.general.map((i) => i.text).join('\n');
    expect(general.contains('وَاسمَع نِدائي إذا نادَيتُكَ'), isTrue);
    expect(shaban.days[15]!.night.where((i) => i.isDua).length, greaterThanOrEqualTo(8));
    expect(shaban.days[3]!.day.where((i) => i.isDua).length, 2);
    expect(shaban.forDay(29, 29)!.night.where((i) => i.isDua), isNotEmpty);
    expect(json.encode([for (final i in shaban.general) i.text]).contains('‌'), isFalse);
  });

  test('رمضان مكتمل: الافتتاح وأبو حمزة، ليالي القدر، دعاء كل يوم، وآخر ليلة تُدمج مع يومها', () {
    final ramadan = AmalMonth.parse(File('assets/data/amal/amal_09.json').readAsStringSync());
    expect(ramadan.month, 9);
    expect(ramadan.complete, isTrue);
    final general = ramadan.general.map((i) => i.text).join('\n');
    expect(general.contains('اللهُمَّ إنّي أفتَتِحُ الثَّناءَ بِحَمدِكَ'), isTrue);
    expect(general.contains('إلهي لا تُؤدِّبني بِعُقوبَتِكَ'), isTrue);
    for (var d = 1; d <= 30; d++) {
      expect(ramadan.days[d]!.day.where((i) => i.isDua), isNotEmpty, reason: 'day $d');
    }
    expect(ramadan.days[19]!.night.where((i) => i.isDua).length, greaterThanOrEqualTo(20));
    expect(ramadan.days[23]!.night.where((i) => i.isDua).length, greaterThanOrEqualTo(5));
    final d30 = ramadan.forDay(30, 30)!;
    expect(d30.night.length, greaterThan(ramadan.days[30]!.night.length));
    final d29 = ramadan.forDay(29, 29)!;
    expect(d29.night.length, greaterThan(ramadan.days[29]!.night.length));
    expect(ramadan.forDay(29, 30)!.night.length, ramadan.days[29]!.night.length);
    expect(json.encode([for (final i in ramadan.general) i.text]).contains('‌'), isFalse);
  });

  test('شوال مكتمل: ليلة العيد ويومه مع قنوت صلاة العيد', () {
    final shawwal = AmalMonth.parse(File('assets/data/amal/amal_10.json').readAsStringSync());
    expect(shawwal.month, 10);
    expect(shawwal.complete, isTrue);
    expect(shawwal.days[1]!.night.where((i) => i.isDua).length, greaterThanOrEqualTo(8));
    final day = shawwal.days[1]!.day.map((i) => i.text).join('\n');
    expect(day.contains('اللَّهُمَّ أهلَ الكِبرياءِ وَالعَظَمَةِ'), isTrue);
    expect(day.contains('وَشَرَفَاً'), isFalse);
    expect(shawwal.days[25]!.day, isNotEmpty);
  });

  test('ذو القعدة مكتمل: صلاة الأحد، ليلة ويوم دحو الأرض، وآخر الشهر', () {
    final qada = AmalMonth.parse(File('assets/data/amal/amal_11.json').readAsStringSync());
    expect(qada.month, 11);
    expect(qada.complete, isTrue);
    expect(qada.general.where((i) => i.isDua).length, 2);
    final d25 = qada.days[25]!.day.map((i) => i.text).join('\n');
    expect(d25.contains('اللهُمَّ داحِيَ الكَعبَةِ'), isTrue);
    expect(qada.forDay(30, 30), isNotNull);
  });

  test('ذو الحجة مكتمل: العشر الأوائل، يوم عرفة ودعاء الحسين، الغدير والمباهلة', () {
    final hijja = AmalMonth.parse(File('assets/data/amal/amal_12.json').readAsStringSync());
    expect(hijja.month, 12);
    expect(hijja.complete, isTrue);
    final arafa = hijja.days[9]!.day.map((i) => i.text).join('\n');
    expect(arafa.contains('الحَمدُ للهِ الَّذي لَيسَ لِقَضائِهِ دافِعٌ'), isTrue);
    expect(arafa.contains('إلهي أنا الفَقيرُ في غِنايَ'), isTrue);
    expect(hijja.days[18]!.day.where((i) => i.isDua).length, greaterThanOrEqualTo(5));
    expect(hijja.days[24]!.day.where((i) => i.isDua), isNotEmpty);
    expect(hijja.forDay(30, 30)!.day.where((i) => i.isDua), isNotEmpty);
  });

  test('محرم مكتمل: أول السنة، ليلة ويوم عاشوراء والزيارة', () {
    final m = AmalMonth.parse(File('assets/data/amal/amal_01.json').readAsStringSync());
    expect(m.month, 1);
    expect(m.complete, isTrue);
    expect(m.days[1]!.day.where((i) => i.isDua).single.repeat, 3);
    final ashura = m.days[10]!.day.map((i) => i.text).join('\n');
    expect(ashura.contains('السَّلامُ عَلَيكَ يا وارِثَ آدَمَ صَفوَةِ اللهِ'), isTrue);
    expect(m.days[10]!.night.where((i) => i.isDua), isNotEmpty);
  });

  test('صفر مكتمل: دعاء الشهر عشر مرات وأيامه حتى آخر يوم', () {
    final m = AmalMonth.parse(File('assets/data/amal/amal_02.json').readAsStringSync());
    expect(m.month, 2);
    expect(m.complete, isTrue);
    final d = m.general.where((i) => i.isDua).single;
    expect(d.repeat, 10);
    expect(d.text.contains('يا مُفضِلُ'), isTrue);
    expect(d.text.contains('وَنَجَّيناهُ'), isTrue);
    expect(m.forDay(29, 29)!.day, isNotEmpty);
  });

  test('ربيع الأول مكتمل: الهجرة والمولد النبوي وأعمال السابع عشر', () {
    final m = AmalMonth.parse(File('assets/data/amal/amal_03.json').readAsStringSync());
    expect(m.month, 3);
    expect(m.complete, isTrue);
    expect(m.days.keys, containsAll([1, 8, 9, 12, 14, 17]));
    expect(m.days[17]!.night, isNotEmpty);
    expect(m.days[17]!.day.length, greaterThanOrEqualTo(8));
  });

  test('ربيع الثاني مكتمل: غرة الشهر ومولد العسكري', () {
    final m = AmalMonth.parse(File('assets/data/amal/amal_04.json').readAsStringSync());
    expect(m.month, 4);
    expect(m.complete, isTrue);
    expect(m.general, isNotEmpty);
    expect(m.days[10]!.day.single.text.contains('العسكري'), isTrue);
  });

  test('جمادى الأولى مكتمل: أيام الزهراء والنصف', () {
    final m = AmalMonth.parse(File('assets/data/amal/amal_05.json').readAsStringSync());
    expect(m.month, 5);
    expect(m.complete, isTrue);
    expect(m.days[13]!.day.single.text.contains('فاطمة الزهراء'), isTrue);
    expect(m.days[15]!.day.single.text.contains('البصرة'), isTrue);
  });

  test('جمادى الآخرة مكتمل: صلاة الشهر وزيارة الزهراء يوم الثالث', () {
    final m = AmalMonth.parse(File('assets/data/amal/amal_06.json').readAsStringSync());
    expect(m.month, 6);
    expect(m.complete, isTrue);
    expect(m.general.where((i) => i.isDua).map((i) => i.repeat), [70, 70, 3, 3]);
    final z = m.days[3]!.day.where((i) => i.isDua).map((i) => i.text).join(' ');
    expect(z.contains('المَمنوعَةُ حَقُّها'), isTrue);
    expect(z.contains('وَأهلِ الأرَضينَ'), isTrue);
  });

  test('اليوم اللي بيه مناسبتان يعرض الولادة قبل الوفاة (١٥ شعبان)', () {
    final cal = HijriCalendar(1448, [], [
      HijriEvent(8, 15, 'wiladah', 'ولادة بقية الله الأعظم', false),
      HijriEvent(8, 15, 'wafat', 'وفاة السفير الرابع', false),
      HijriEvent(4, 10, 'wiladah', 'ولادة الإمام الحسن العسكري', false),
      HijriEvent(4, 10, 'wafat', 'وفاة السيدة المعصومة', false),
      HijriEvent(10, 15, 'wafat', 'وفاة عبد العظيم', false),
      HijriEvent(10, 15, 'shahadah', 'شهادة حمزة', false),
    ]);
    final sh = cal.monthOccasions(8, 30)[15]!;
    expect(sh.map((e) => e.type), ['wiladah', 'wafat']); // الاثنتان تظهران والولادة أولاً
    expect(cal.monthOccasions(4, 30)[10]!.first.type, 'wiladah');
    expect(cal.monthOccasions(10, 30)[15]!.map((e) => e.type), ['shahadah', 'wafat']);
  });

  test('مناسبة آخر الشهر تتبع طول الشهر الفعلي', () {
    final cal = HijriCalendar(1448, [], [
      HijriEvent(5, 30, 'wafat', 'وفاة السفير الثاني', false, const {}, true),
    ]);
    expect(cal.monthOccasions(5, 29)[29]!.single.type, 'wafat');
    expect(cal.monthOccasions(5, 30)[30]!.single.type, 'wafat');
  });

  test('تصحيحات الطبعة المطبوعة باقية في النص', () {
    final all = [
      for (final d in rajab.days.values) ...[...d.night, ...d.day].map((i) => i.text),
    ].join('\n');
    for (final fixed in ['أهِلَّهُ عَلَينا', 'يَومَ الآزِفَةِ', 'وَارضَ عَنّي', 'وَالصِّحَّةَ', 'وَهُوَ حَيٌّ لا']) {
      expect(all.contains(fixed), isTrue, reason: fixed);
    }
    expect(all.contains('‌'), isFalse);
  });

  for (final code in ['ar', 'en', 'de', 'fa', 'tr', 'ckb']) {
    testWidgets('الأشهر ويوم ١ رجب تنبني [$code]', (tester) async {
      SharedPreferences.setMockInitialValues({});
      Widget app(Widget home) => MaterialApp(
            locale: Locale(code),
            supportedLocales: [Locale(code)],
            localizationsDelegates: [
              for (final d in GlobalMaterialLocalizations.delegates) FallbackDelegate(d),
            ],
            home: home,
          );
      await tester.runAsync(() async {
        await tester.pumpWidget(app(const AmalMonthsScreen()));
        await Future<void>.delayed(const Duration(milliseconds: 400));
      });
      await tester.pump();
      await tester.pumpWidget(app(AmalDayScreen(month: 7, day: 1, amal: rajab)));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
