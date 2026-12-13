// التقويم الهجري والمناسبات - من كراس مواقيت الأهلة الصادر عن مكتب سماحة السيد السيستاني (دام ظله).
// بداية الشهور القمرية تعتمد على ثبوت رؤية الهلال شرعاً؛ البدايات هنا متوقعة حتى يُعلن الثبوت.

import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

import 'hijri_offset.dart';

class HijriMonth {
  final int month;
  final String name;
  final DateTime start; // تاريخ ميلادي محلي (بدون وقت)
  final int length;
  final bool confirmed;
  HijriMonth(this.month, this.name, this.start, this.length, this.confirmed);
}

class HijriEvent {
  final int month, day;
  final String type, text; // text = النص العربي الأصلي من كراس المكتب
  final bool riwaya;
  final Map<String, String> translations; // en, de, fa, tr, ckb
  final bool lastDayOfMonth; // مناسبة «آخر الشهر»: تتبع طول الشهر الفعلي لا رقماً ثابتاً
  HijriEvent(this.month, this.day, this.type, this.text, this.riwaya,
      [this.translations = const {}, this.lastDayOfMonth = false]);

  /// يوم المناسبة ضمن شهر طوله [length]
  int dayIn(int length) => lastDayOfMonth ? length : day;

  /// أولوية العرض لما تجتمع أكثر من مناسبة باليوم نفسه (الأصغر أولى)
  int get rank => const {'eid': 0, 'wiladah': 1, 'shahadah': 2, 'wafat': 3}[type] ?? 4;

  /// النص بلغة التطبيق، وإذا ما متوفر يرجع للعربي
  String textFor(String lang) => lang == 'ar' ? text : (translations[lang] ?? text);
}

class HijriDate {
  final int year, month, day;
  final String monthName;
  final bool confirmed;
  HijriDate(this.year, this.month, this.day, this.monthName, this.confirmed);
}

class UpcomingEvent {
  final HijriEvent event;
  final int daysAway; // 0 = اليوم
  UpcomingEvent(this.event, this.daysAway);
}

class HijriCalendar {
  final int year;
  final List<HijriMonth> months;
  final List<HijriEvent> events;
  HijriCalendar(this.year, this.months, this.events);

  static Future<HijriCalendar> load() async {
    final raw = await rootBundle.loadString('assets/data/events_1448.json');
    final j = jsonDecode(raw) as Map<String, dynamic>;
    // تعديل المستخدم (± أيام) يزيح بدايات كل الأشهر حتى يطابق ثبوت الهلال عند مرجعه
    final off = HijriOffset.instance.value;
    final months = (j['months'] as List).map((m) {
      final s = DateTime.parse(m['expected_start'] as String);
      return HijriMonth(m['month'] as int, m['name'] as String,
          DateTime(s.year, s.month, s.day + off), m['expected_length'] as int,
          m['status'] == 'confirmed');
    }).toList();
    final i18n = jsonDecode(
        await rootBundle.loadString('assets/data/events_1448_i18n.json')) as Map<String, dynamic>;
    final list = j['events'] as List;
    final events = [
      for (var i = 0; i < list.length; i++)
        HijriEvent(
          list[i]['month'] as int,
          list[i]['day'] as int,
          list[i]['type'] as String,
          list[i]['text'] as String,
          list[i]['riwaya'] as bool,
          (i18n['$i'] as Map<String, dynamic>?)?.cast<String, String>() ?? const {},
          list[i]['last_day_of_month'] == true,
        ),
    ];
    return HijriCalendar(j['year'] as int, months, events);
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// يرجع null إذا التاريخ خارج السنة المتوفرة بالبيانات
  HijriDate? toHijri(DateTime date) {
    final d = _day(date);
    for (final m in months) {
      final diff = d.difference(m.start).inDays;
      if (diff >= 0 && diff < m.length) {
        return HijriDate(year, m.month, diff + 1, m.name, m.confirmed);
      }
    }
    return null;
  }

  DateTime? _toGregorian(HijriEvent e) {
    final m = months.firstWhere((x) => x.month == e.month);
    final day = e.dayIn(m.length);
    if (day > m.length) return null;
    return m.start.add(Duration(days: day - 1));
  }

  /// مناسبات كل يوم من الشهر كلها، مرتبة بالأولوية (العيد ثم الولادة ثم الشهادة ثم الوفاة)
  /// حتى لا تختفي مناسبة تحت أخرى باليوم نفسه
  Map<int, List<HijriEvent>> monthOccasions(int month, int length) {
    final out = <int, List<HijriEvent>>{};
    for (final e in events) {
      if (e.month != month || e.type == 'tarikhi') continue;
      final d = e.dayIn(length);
      if (d < 1 || d > length) continue;
      (out[d] ??= []).add(e);
    }
    for (final l in out.values) {
      // ترتيب ثابت: نفس الأولوية تبقى بترتيب الكراس
      final order = {for (final (i, e) in l.indexed) e: i};
      l.sort((a, b) => a.rank != b.rank ? a.rank.compareTo(b.rank) : order[a]!.compareTo(order[b]!));
    }
    return out;
  }

  /// مناسبة اليوم إن وجدت، وإلا أقرب مناسبة قادمة (نتجاوز الأحداث التاريخية العامة)
  UpcomingEvent? nextOccasion(DateTime from) {
    final today = _day(from);
    UpcomingEvent? best;
    for (final e in events) {
      if (e.type == 'tarikhi') continue;
      final g = _toGregorian(e);
      if (g == null) continue;
      final days = g.difference(today).inDays;
      if (days < 0) continue;
      if (best == null ||
          days < best.daysAway ||
          (days == best.daysAway && e.rank < best.event.rank)) {
        best = UpcomingEvent(e, days);
      }
    }
    return best;
  }
}
