import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nibras_al_muslim/data/duas.dart';
import 'package:nibras_al_muslim/data/ziyarat.dart';
import 'package:nibras_al_muslim/l10n/strings.dart';

// الزيارات: لكل زيارة ملف واسم بكل اللغات، وتصحيحات المطبوع باقية
void main() {
  DuaText load(String id) => DuaText.parse(File('assets/data/ziyarat/$id.json').readAsStringSync());
  String t(String id) => load(id).items.where((i) => i.isDua).map((i) => i.text).join('\n');

  test('كل زيارة لها ملف ونص واسم بكل اللغات، والترتيب رجب ثم شعبان ثم رمضان', () {
    expect(Ziyarat.groups.map((g) => g.month), [7, 8, 9]);
    for (final id in Ziyarat.all) {
      expect(load(id).items.where((i) => i.isDua), isNotEmpty, reason: id);
      for (final p in packs.values) {
        expect(p.strings['zy_$id'], isNotNull, reason: id);
      }
    }
  });

  test('تصحيحات المطبوع', () {
    expect(t('husayn_rajab').contains('يا حُسَينَ بنَ عَلِيٍّ'), isTrue);
    expect(t('ghufayla').contains('يا شَهِيدُ بنَ الشَّهِيدِ'), isTrue);
    expect(t('husayn_shaban').contains('أيُّها العَبدُ الصَّالِحُ الزَّكِيُّ أُودِعُكَ'), isTrue);
    expect(t('mabath').contains('وَأنَّ الأئِمَّةَ الطَّاهِرِينَ'), isTrue);
    expect(t('mabath').contains('بِأيدِكَ'), isTrue);
  });
}
