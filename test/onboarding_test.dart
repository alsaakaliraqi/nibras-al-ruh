import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nibras_al_muslim/l10n/locale_controller.dart';
import 'package:nibras_al_muslim/l10n/strings.dart';
import 'package:nibras_al_muslim/ui/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// طريقة الاستخدام: خمس شاشات تنبني بكل اللغات، ونصوصها موجودة، وتنحفظ بعد «ابدأ»
void main() {
  Widget app(String code, Widget home) => MaterialApp(
        locale: Locale(code),
        supportedLocales: [Locale(code)],
        localizationsDelegates: [
          for (final d in GlobalMaterialLocalizations.delegates) FallbackDelegate(d),
        ],
        home: home,
      );

  test('نصوص طريقة الاستخدام بكل اللغات', () {
    for (final p in packs.values) {
      for (final k in ['obGuide', 'obNext', 'obStart', 'ob1Title', 'ob1Body', 'ob1Items', 'ob2Title',
          'ob2JafariSub', 'ob2SunniSub', 'ob2Hint', 'ob3Title', 'ob3Body', 'ob3WhyTitle', 'ob3Why',
          'ob3Btn', 'ob3Done', 'ob4Title', 'ob4Body', 'ob5Title', 'ob5Body', 'ob5Btn', 'ob5Done']) {
        expect(p.strings[k], isNotNull, reason: k);
      }
    }
  });

  for (final code in ['ar', 'en', 'de', 'fa', 'tr', 'ckb']) {
    testWidgets('الشاشات الخمس تنبني [$code]', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(app(code, const OnboardingScreen(fromSettings: true)));
      await tester.pump();
      final s = S(code);
      expect(find.text(s.t('ob1Title')), findsOneWidget);
      for (final t in ['ob2Title', 'ob3Title', 'ob4Title', 'ob5Title']) {
        await tester.tap(find.text(s.t('obNext')));
        await tester.pumpAndSettle();
        expect(find.text(s.t(t)), findsOneWidget, reason: t);
      }
      expect(find.text(s.t('obStart')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('«ابدأ» يحفظ إن المستخدم شاف طريقة الاستخدام', (tester) async {
    SharedPreferences.setMockInitialValues({});
    expect(await OnboardingScreen.done(), isFalse);
    await tester.pumpWidget(app('ar', Builder(
            builder: (c) => TextButton(
                onPressed: () => Navigator.of(c).push(
                    MaterialPageRoute(builder: (_) => const OnboardingScreen(fromSettings: true))),
                child: const Text('open')))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final s = S('ar');
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text(s.t('obNext')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text(s.t('obStart')));
    await tester.pumpAndSettle();
    expect(await OnboardingScreen.done(), isTrue);
    expect(find.text('open'), findsOneWidget);
  });
}
