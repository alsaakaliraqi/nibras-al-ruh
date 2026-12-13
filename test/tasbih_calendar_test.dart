import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nibras_al_muslim/l10n/locale_controller.dart';
import 'package:nibras_al_muslim/ui/calendar_screen.dart';
import 'package:nibras_al_muslim/ui/tasbih_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// المسبحة والتقويم: الترتيب والعدّ، وبناء الصفحات بكل اللغات
void main() {
  test('تسبيح الزهراء: 34 تكبيرة ثم 33 تحميدة ثم 33 تسبيحة', () {
    expect(zahraSteps.map((d) => d.target), [34, 33, 33]);
    expect(zahraSteps.first.text, 'اللهُ أكبَرُ');
  });

  Widget app(String code, Widget home) => MaterialApp(
        locale: Locale(code),
        supportedLocales: [Locale(code)],
        localizationsDelegates: [
          for (final d in GlobalMaterialLocalizations.delegates) FallbackDelegate(d),
        ],
        home: home,
      );

  testWidgets('المسبحة تعدّ وتنتقل للمرحلة التالية', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(app('ar', const TasbihScreen()));
    await tester.pump();
    expect(find.text('0 / 34'), findsOneWidget);
    for (var i = 0; i < 34; i++) {
      await tester.tap(find.textContaining('/ 34'));
      await tester.pump();
    }
    expect(find.text('0 / 33'), findsOneWidget);
    expect(find.text('الحَمدُ للهِ'), findsOneWidget);
  });

  for (final code in ['ar', 'en', 'de', 'fa', 'tr', 'ckb']) {
    testWidgets('المسبحة والتقويم ينبنيان [$code]', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(app(code, const TasbihScreen()));
      await tester.pump();
      await tester.runAsync(() async {
        await tester.pumpWidget(app(code, const CalendarScreen()));
        await Future<void>.delayed(const Duration(milliseconds: 400));
      });
      await tester.pump();
      expect(find.byType(PageView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
