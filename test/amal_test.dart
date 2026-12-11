import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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
