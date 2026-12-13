import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'taqibat.dart';

/// دعاء من الأدعية المشهورة في مفاتيح الجنان (النص مطابق للطبعة المطبوعة)
class DuaText {
  final String id;
  final List<int> pages; // صفحات المطبوع (من، إلى)
  final List<TaqibItem> items;
  const DuaText(this.id, this.pages, this.items);

  /// الأدعية المشهورة بترتيب المفاتيح (الباب الأول، الفصل السادس)
  static const order = [
    'sabah',
    'kumayl',
    'asharat',
    'simat',
    'mashlul',
    'yastashir',
    'mujir',
    'adila',
    'jawshan_kabir',
    'jawshan_saghir',
  ];

  /// الأدعية التي اكتملت مطابقتها وأُضيفت حتى الآن
  static const available = [
    'sabah',
    'kumayl',
    'asharat',
    'simat',
    'mashlul',
    'yastashir',
    'mujir',
    'adila',
    'jawshan_kabir',
    'jawshan_saghir',
  ];

  static List<String> get ready => [for (final id in order) if (available.contains(id)) id];

  static final _cache = <String, DuaText>{};

  static Future<DuaText?> load(String id) async {
    if (!available.contains(id)) return null;
    return loadFrom('duas', id);
  }

  /// تحميل نص من مجلد بيانات (الأدعية أو الزيارات)
  static Future<DuaText> loadFrom(String folder, String id) async {
    final key = '$folder/$id';
    if (_cache[key] != null) return _cache[key]!;
    return _cache[key] = parse(await rootBundle.loadString('assets/data/$folder/$id.json'));
  }

  static DuaText parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return DuaText(
      j['id'] as String,
      [for (final p in (j['pages'] as List? ?? const [])) p as int],
      [for (final i in j['items'] as List) TaqibItem.fromJson(i as Map<String, dynamic>)],
    );
  }
}
