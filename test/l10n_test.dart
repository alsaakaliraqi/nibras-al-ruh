import 'package:flutter_test/flutter_test.dart';
import 'package:nibras_al_muslim/l10n/strings.dart';

// يتأكد إن كل لغة مترجمة بالكامل: نفس مفاتيح العربية، بدون قيم فارغة، والقوائم كاملة.
// إذا انضاف نص جديد أو لغة جديدة ونقص شي، هذا الاختبار يفشل قبل النشر.
void main() {
  final ar = packs['ar']!;

  test('كل اللغات المسجّلة لها ملف نصوص', () {
    for (final l in supportedLangs) {
      expect(packs.containsKey(l.code), isTrue, reason: 'ملف اللغة ناقص: ${l.code}');
    }
  });

  for (final entry in packs.entries) {
    final code = entry.key;
    final p = entry.value;

    test('[$code] نفس مفاتيح العربية بالضبط', () {
      final missing = ar.strings.keys.toSet().difference(p.strings.keys.toSet());
      final extra = p.strings.keys.toSet().difference(ar.strings.keys.toSet());
      expect(missing, isEmpty, reason: 'نصوص غير مترجمة: $missing');
      expect(extra, isEmpty, reason: 'نصوص زائدة: $extra');
    });

    test('[$code] لا توجد نصوص فارغة', () {
      final empty = p.strings.entries
          .where((e) => e.value.trim().isEmpty && !(allowedEmpty[e.key]?.contains(code) ?? false))
          .map((e) => e.key)
          .toList();
      expect(empty, isEmpty, reason: 'نصوص فارغة: $empty');
    });

    test('[$code] الأيام والأشهر كاملة', () {
      expect(p.weekdays.length, 7);
      expect(p.gregorianMonths.length, 12);
      expect(p.hijriMonths.length, 12);
    });

    test('[$code] صفحة الإهداء مترجمة', () {
      for (final k in ['dedTitle', 'ded1', 'ded2', 'ded3', 'continue']) {
        expect(p.strings[k]?.isNotEmpty ?? false, isTrue, reason: '$k ناقص');
      }
    });
  }
}
