// التقويم الهجري والمناسبات - من كراس مواقيت الأهلة الصادر عن مكتب سماحة السيد السيستاني (دام ظله).
// بداية الشهور القمرية تعتمد على ثبوت رؤية الهلال شرعاً؛ البدايات هنا متوقعة حتى يُعلن الثبوت.

import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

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
  final String type, text;
  final bool riwaya;
  HijriEvent(this.month, this.day, this.type, this.text, this.riwaya);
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
    final months = (j['months'] as List).map((m) {
      final s = DateTime.parse(m['expected_start'] as String);
      return HijriMonth(m['month'] as int, m['name'] as String,
          DateTime(s.year, s.month, s.day), m['expected_length'] as int,
          m['status'] == 'confirmed');
    }).toList();
    final events = (j['events'] as List)
        .map((e) => HijriEvent(e['month'] as int, e['day'] as int,
            e['type'] as String, e['text'] as String, e['riwaya'] as bool))
        .toList();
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

  DateTime? _toGregorian(int month, int day) {
    final m = months.firstWhere((x) => x.month == month);
    if (day > m.length) return null;
    return m.start.add(Duration(days: day - 1));
  }

  /// مناسبة اليوم إن وجدت، وإلا أقرب مناسبة قادمة (نتجاوز الأحداث التاريخية العامة)
  UpcomingEvent? nextOccasion(DateTime from) {
    final today = _day(from);
    UpcomingEvent? best;
    for (final e in events) {
      if (e.type == 'tarikhi') continue;
      final g = _toGregorian(e.month, e.day);
      if (g == null) continue;
      final days = g.difference(today).inDays;
      if (days < 0) continue;
      if (best == null || days < best.daysAway) best = UpcomingEvent(e, days);
    }
    return best;
  }
}
