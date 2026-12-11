import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nibras_al_muslim/l10n/locale_controller.dart';
import 'package:nibras_al_muslim/services/favorites.dart';
import 'package:nibras_al_muslim/ui/sections.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(String code, Widget home) => MaterialApp(
      locale: Locale(code),
      supportedLocales: [Locale(code)],
      localizationsDelegates: [
        for (final d in GlobalMaterialLocalizations.delegates) FallbackDelegate(d),
      ],
      home: Scaffold(body: home),
    );

// يتأكد إن الأقسام التسعة والمفضلة تنبني بكل اللغات، وإن الإضافة للمفضلة تشتغل
void main() {
  test('الأقسام عشرة وبالترتيب المعتمد (القرآن أولاً ثم الختمات)', () {
    expect(sections.map((e) => e.id).toList(), [
      'quran', 'khatmat', 'prayerTimes', 'ziyarat', 'duas', 'tasbih', 'taqibat',
      'qibla', 'calendar', 'amal',
    ]);
  });

  for (final code in ['ar', 'en', 'de', 'fa', 'tr', 'ckb']) {
    testWidgets('الأقسام والمفضلة تنبني [$code]', (tester) async {
      SharedPreferences.setMockInitialValues({});
      // شاشة طويلة حتى تنبني البطاقات التسع كلها (الشبكة تبني الظاهر فقط)
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 2000);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(code, const SectionsScreen(pos: null)));
      await tester.pump();
      expect(find.byIcon(Icons.star_outline_rounded), findsNWidgets(sections.length));
      await tester.pumpWidget(_app(code, const FavoritesScreen(pos: null)));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }

  test('الإضافة والإزالة من المفضلة تنحفظ', () async {
    SharedPreferences.setMockInitialValues({});
    final f = Favorites.instance;
    await f.load();
    expect(await f.toggle('section:qibla'), isTrue);
    expect(f.contains('section:qibla'), isTrue);
    expect((await SharedPreferences.getInstance()).getStringList('favorites'),
        ['section:qibla']);
    expect(await f.toggle('section:qibla'), isFalse);
    expect(f.ids, isEmpty);
  });
}
