import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nibras_al_muslim/data/duas.dart';
import 'package:nibras_al_muslim/l10n/strings.dart';

// الأدعية المشهورة: كل دعاء متاح له ملف صحيح، وتصحيحات المطبوع باقية في النص
void main() {
  DuaText load(String id) =>
      DuaText.parse(File('assets/data/duas/$id.json').readAsStringSync());

  test('كل دعاء متاح له ملف ونص واسم بكل اللغات', () {
    for (final id in DuaText.available) {
      expect(DuaText.order, contains(id));
      final d = load(id);
      expect(d.id, id);
      expect(d.items.where((i) => i.isDua), isNotEmpty);
      for (final p in packs.values) {
        expect(p.strings['dua_$id'], isNotNull, reason: 'اسم $id ناقص');
      }
    }
  });

  test('دعاء الصباح: تصحيحات الطبعة المطبوعة', () {
    final t = load('sabah').items.where((i) => i.isDua).map((i) => i.text).join('\n');
    expect(t.startsWith('بِسمِ اللهِ الرَّحمنِ الرَّحيمِ'), isTrue);
    for (final w in [
      'بِنُطقِ تَبَلُّجِهِ',
      'نَزَقَ الخُرُقِ',
      'لِقائِدِ الأمَلِ',
      'مِنَ الذُّنوبِ هارِباً',
      'فَيا مَن تَوَحَّدَ',
      'لِكَشفِ الضُّرِّ',
      'يا سَتّارَ العُيوبِ، يا عَلّامَ الغُيوبِ، وَيا كاشِفَ الكُروبِ',
    ]) {
      expect(t.contains(w), isTrue, reason: w);
    }
  });
}
