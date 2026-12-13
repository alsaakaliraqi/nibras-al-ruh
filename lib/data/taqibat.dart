import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// عنصر تعقيب: دعاء (نص عربي يُقرأ كما هو) أو ملاحظة (رواية/طريقة، بالعربية)
class TaqibItem {
  final bool isDua;
  final String text; // النص العربي من مفاتيح الجنان (مطابق للمطبوع)
  final String? step; // مفتاح تعليمة مترجمة (ثم تقول، بعد تسبيح الزهراء…)
  final String? instr; // نص التعليمة العربي الأصلي إن وجد
  final int? repeat; // عدد التكرار
  final List<String> refs; // إحالات إلى نصوص موجودة في التطبيق: 'duas:kumayl'، 'ziyarat:husayn_rajab'

  const TaqibItem(
      {required this.isDua, required this.text, this.step, this.instr, this.repeat, this.refs = const []});

  factory TaqibItem.fromJson(Map<String, dynamic> j) => TaqibItem(
        isDua: j['k'] == 'dua',
        text: j['text'] as String,
        step: j['step'] as String?,
        instr: j['instr'] as String?,
        repeat: j['n'] as int?,
        refs: [for (final r in (j['refs'] as List? ?? const [])) r as String],
      );
}

class TaqibSection {
  final String id; // general, fajr, dhuhr, asr, maghrib, isha
  final List<TaqibItem> items;
  const TaqibSection(this.id, this.items);
}

class Taqibat {
  final String source;
  final List<TaqibSection> sections;
  const Taqibat(this.source, this.sections);

  static const order = ['general', 'fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

  /// مفاتيح أسماء الأقسام في ملفات اللغات
  static String titleKey(String id) => 'tq_$id';

  static Future<Taqibat> load() async =>
      parse(await rootBundle.loadString('assets/data/taqibat.json'));

  static Taqibat parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return Taqibat(j['source'] as String, [
      for (final s in j['sections'] as List)
        TaqibSection(s['id'] as String, [
          for (final i in s['items'] as List) TaqibItem.fromJson(i as Map<String, dynamic>),
        ]),
    ]);
  }

  /// قسم التعقيب الذي يفتحه إشعار الصلاة: الظهر يفتح الظهر، والمغرب يفتح المغرب
  static String sectionForPrayer(String prayer) => order.contains(prayer) ? prayer : 'general';
}
