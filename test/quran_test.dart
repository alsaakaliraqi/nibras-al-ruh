import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nibras_al_muslim/data/quran.dart';
import 'package:nibras_al_muslim/l10n/locale_controller.dart';
import 'package:nibras_al_muslim/ui/khatma_screen.dart';
import 'package:nibras_al_muslim/ui/quran_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// يتأكد إن نص القرآن كامل ومطابق لملف Tanzil، وإن الفهرس والقراءة يعملان بكل اللغات
void main() {
  final textFile = File('assets/quran/quran-uthmani.txt').readAsStringSync();
  final quran = Quran.parse(textFile, File('assets/quran/quran-data.xml').readAsStringSync());

  test('114 سورة و6236 آية، ولا آية فارغة', () {
    expect(quran.suras.length, 114);
    expect(quran.suras.fold<int>(0, (a, s) => a + s.ayas), 6236);
    for (final s in quran.suras) {
      for (final a in quran.ayatOf(s.index)) {
        expect(a.trim(), isNotEmpty, reason: 'سورة ${s.index}');
      }
    }
  });

  test('ملف Tanzil كما هو مع نص الحقوق', () {
    expect(textFile.contains('Tanzil Quran Text'), isTrue);
    expect(textFile.contains('CHANGING IT IS NOT ALLOWED'), isTrue);
    expect(quran.aya(1, 1).startsWith('بِسْمِ'), isTrue);
  });

  test('البسملة عنوان لكل سورة عدا الفاتحة والتوبة، والعرض لا يحذف غيرها', () {
    for (final s in quran.suras) {
      final expected = s.index != 1 && s.index != 9;
      expect(quran.hasBasmalaHeader(s.index), expected, reason: 'سورة ${s.index}');
      if (expected) {
        expect(quran.aya(s.index, 1).endsWith(' ${quran.displayAya(s.index, 1)}'), isTrue);
        expect(quran.displayAya(s.index, 1).length,
            lessThan(quran.aya(s.index, 1).length - 30));
      }
    }
  });

  test('الأجزاء الثلاثون تغطي القرآن كله بلا تكرار ولا نقص', () {
    expect(quran.juzs.length, 30);
    final seen = <String>{};
    for (var j = 1; j <= 30; j++) {
      for (final r in quran.juzRanges(j)) {
        for (var a = r.from; a <= r.to; a++) {
          expect(seen.add('${r.sura}:$a'), isTrue, reason: 'مكرر ${r.sura}:$a');
        }
      }
    }
    expect(seen.length, 6236);
    expect(quran.juzRanges(1).first.sura, 1);
    expect(quran.juzRanges(30).last.sura, 114);
  });

  test('اسم السورة يُكتب «سورة …»', () {
    expect(quran.suras.first.title, 'سورة الفاتحة');
    expect(quran.suras[1].title, 'سورة البقرة');
  });

  Widget app(String code, Widget home) => MaterialApp(
        locale: Locale(code),
        supportedLocales: [Locale(code)],
        localizationsDelegates: [
          for (final d in GlobalMaterialLocalizations.delegates) FallbackDelegate(d),
        ],
        home: home,
      );

  for (final code in ['ar', 'en', 'de', 'fa', 'tr', 'ckb']) {
    testWidgets('الفهرس وسورة البقرة تنبني [$code]', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(() async {
        await tester.pumpWidget(app(code, const QuranScreen()));
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await tester.pump();
      expect(find.byType(TextField), findsOneWidget);
      await tester.runAsync(() async {
        await tester.pumpWidget(app(code, const SuraScreen(sura: 2)));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('الختمات والجزء الأول ينبنيان [$code]', (tester) async {
      SharedPreferences.setMockInitialValues({'khatma_done': ['1', '2']});
      await tester.runAsync(() async {
        await tester.pumpWidget(app(code, const KhatmaScreen()));
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await tester.runAsync(() async {
        await tester.pumpWidget(app(code, const JuzScreen(juz: 1)));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
