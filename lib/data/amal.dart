import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'taqibat.dart';

/// أعمال ليلة ويوم من أيام الشهر
class AmalDay {
  final List<TaqibItem> night; // الليلة التي تسبق اليوم
  final List<TaqibItem> day;
  const AmalDay(this.night, this.day);
}

/// أعمال شهر هجري من مفاتيح الجنان (الأدعية مطابقة للطبعة المطبوعة)
class AmalMonth {
  final int month;
  final bool complete; // false: الشهر قيد الإعداد والمطابقة
  final List<TaqibItem> general;
  final Map<int, AmalDay> days;
  const AmalMonth(this.month, this.complete, this.general, this.days);

  /// الأشهر التي أُضيفت أعمالها حتى الآن
  static const available = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];

  /// مفتاح «آخر يوم من الشهر» في ملف البيانات ("last")
  static const lastDay = 0;

  /// أعمال اليوم [d]، مع «آخر يوم» حين يكون [d] آخر أيام الشهر ([length])
  AmalDay? forDay(int d, int length) {
    final own = days[d];
    final last = d == length ? days[lastDay] : null;
    if (own == null || last == null) return own ?? last;
    return AmalDay([...own.night, ...last.night], [...own.day, ...last.day]);
  }

  static final _cache = <int, AmalMonth>{};

  static Future<AmalMonth?> load(int month) async {
    if (!available.contains(month)) return null;
    if (_cache[month] != null) return _cache[month];
    final raw = await rootBundle
        .loadString('assets/data/amal/amal_${month.toString().padLeft(2, '0')}.json');
    return _cache[month] = parse(raw);
  }

  static List<TaqibItem> _items(dynamic l) => [
        for (final i in (l as List?) ?? const []) TaqibItem.fromJson(i as Map<String, dynamic>),
      ];

  static AmalMonth parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return AmalMonth(
      j['month'] as int,
      j['complete'] as bool? ?? false,
      _items(j['general']),
      {
        for (final e in (j['days'] as Map<String, dynamic>).entries)
          (e.key == 'last' ? lastDay : int.parse(e.key)): AmalDay(_items(e.value['night']), _items(e.value['day'])),
      },
    );
  }
}
