import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nibras_al_muslim/l10n/strings.dart';

// يتأكد إن كل مناسبة تظهر على الشاشة الرئيسية (غير الأحداث التاريخية) مترجمة لكل اللغات المدعومة.
// إذا انضافت لغة جديدة أو مناسبة جديدة بدون ترجمة، هذا الاختبار يفشل.
void main() {
  final events = (jsonDecode(File('assets/data/events_1448.json').readAsStringSync())
      as Map<String, dynamic>)['events'] as List;
  final i18n = jsonDecode(File('assets/data/events_1448_i18n.json').readAsStringSync())
      as Map<String, dynamic>;
  final langs = supportedLangs.map((l) => l.code).where((c) => c != 'ar').toList();

  test('كل مناسبات الشاشة الرئيسية مترجمة لكل اللغات', () {
    final missing = <String>[];
    for (var i = 0; i < events.length; i++) {
      if (events[i]['type'] == 'tarikhi') continue;
      final tr = i18n['$i'] as Map<String, dynamic>?;
      for (final l in langs) {
        final v = tr?[l] as String?;
        if (v == null || v.trim().isEmpty) missing.add('#$i:$l');
      }
    }
    expect(missing, isEmpty, reason: 'ترجمات ناقصة: $missing');
  });
}
