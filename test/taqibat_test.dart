import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nibras_al_muslim/data/taqibat.dart';
import 'package:nibras_al_muslim/l10n/locale_controller.dart';
import 'package:nibras_al_muslim/l10n/strings.dart';
import 'package:nibras_al_muslim/ui/taqibat_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// يتأكد إن ملف التعقيبات كامل، وإن كل تعليمة مترجمة بكل اللغات، وإن الصفحة تنبني بكل لغة
void main() {
  final data = Taqibat.parse(File('assets/data/taqibat.json').readAsStringSync());

  test('الأقسام الستة موجودة بالترتيب ولكل قسم دعاء واحد على الأقل', () {
    expect(data.sections.map((e) => e.id).toList(), Taqibat.order);
    for (final sec in data.sections) {
      expect(sec.items.where((i) => i.isDua), isNotEmpty, reason: sec.id);
      for (final i in sec.items) {
        expect(i.text.trim(), isNotEmpty, reason: sec.id);
        if (i.repeat != null) expect(i.repeat, greaterThan(0));
      }
    }
  });

  test('التصحيحات المطابقة للطبعة المطبوعة باقية في النص', () {
    final all = data.sections.expand((s) => s.items).map((i) => i.text).join('\n');
    for (final fixed in ['وَأسألُهُ الجَنَّةَ', 'أذِيَّةٍ', 'وَنَجَّيناهُ', 'أتَبَرَّأُ']) {
      expect(all.contains(fixed), isTrue, reason: fixed);
    }
  });

  test('كل التعليمات وأسماء الأقسام مترجمة بكل اللغات', () {
    final keys = {
      for (final sec in data.sections) ...[
        Taqibat.titleKey(sec.id),
        for (final i in sec.items) ?i.step,
      ],
    };
    for (final entry in packs.entries) {
      for (final k in keys) {
        expect(entry.value.strings[k]?.trim().isNotEmpty ?? false, isTrue,
            reason: '[${entry.key}] $k');
      }
    }
  });

  for (final code in ['ar', 'en', 'de', 'fa', 'tr', 'ckb']) {
    testWidgets('صفحة التعقيبات تنبني [$code]', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(() async {
        await tester.pumpWidget(MaterialApp(
          locale: Locale(code),
          supportedLocales: [Locale(code)],
          localizationsDelegates: [
            for (final d in GlobalMaterialLocalizations.delegates) FallbackDelegate(d),
          ],
          home: const TaqibatScreen(initial: 'fajr'),
        ));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      expect(find.byType(Tab), findsNWidgets(6));
      expect(tester.takeException(), isNull);
    });
  }
}
