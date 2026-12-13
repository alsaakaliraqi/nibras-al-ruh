import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nibras_al_muslim/data/duas.dart';
import 'package:nibras_al_muslim/data/ziyarat.dart';
import 'package:nibras_al_muslim/l10n/strings.dart';
import 'package:nibras_al_muslim/ui/ref_links.dart';

// كل إحالة في الأعمال والزيارات تشير إلى نص موجود وله اسم بكل اللغات
void main() {
  Iterable<Map> items(Object? x) sync* {
    if (x is Map) {
      if (x.containsKey('k') && x.containsKey('text')) {
        yield x;
      } else {
        for (final v in x.values) {
          yield* items(v);
        }
      }
    } else if (x is List) {
      for (final v in x) {
        yield* items(v);
      }
    }
  }

  test('الإحالات صحيحة', () {
    final files = [
      for (final m in ['07', '08', '09']) 'assets/data/amal/amal_$m.json',
      for (final id in Ziyarat.all) 'assets/data/ziyarat/$id.json',
    ];
    var n = 0;
    for (final f in files) {
      for (final it in items(jsonDecode(File(f).readAsStringSync()))) {
        for (final r in (it['refs'] as List? ?? const [])) {
          n++;
          final p = (r as String).split(':');
          expect(p[0] == 'duas' ? DuaText.available.contains(p[1]) : Ziyarat.all.contains(p[1]), isTrue,
              reason: '$f $r');
          for (final pk in packs.values) {
            expect(pk.strings[RefLinks.labelKey(r)], isNotNull, reason: r);
          }
        }
      }
    }
    expect(n, greaterThanOrEqualTo(14));
  });
}
