import 'package:material_ui/material_ui.dart';

import '../data/hijri_calendar.dart';
import '../data/hijri_offset.dart';
import '../l10n/strings.dart';
import 'prayer_view.dart';
import 'theme.dart';

/// التقويم المقدس: أشهر السنة الهجرية بأيامها وما يقابلها ميلادياً، ومناسبات كل شهر
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  Future<HijriCalendar> _cal = HijriCalendar.load();
  PageController? _pages;

  void _reload() => setState(() => _cal = HijriCalendar.load());

  @override
  void initState() {
    super.initState();
    HijriOffset.instance.addListener(_reload);
  }

  @override
  void dispose() {
    HijriOffset.instance.removeListener(_reload);
    _pages?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return NibrasPage(
      title: s.t('secCalendar'),
      child: FutureBuilder<HijriCalendar>(
        future: _cal,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator(color: NibrasColors.goldLight));
          }
          final cal = snap.data!;
          final today = cal.toHijri(DateTime.now());
          _pages ??= PageController(initialPage: (today?.month ?? 1) - 1);
          return PageView.builder(
            controller: _pages,
            itemCount: cal.months.length,
            itemBuilder: (context, i) => _MonthView(cal: cal, info: cal.months[i], today: today),
          );
        },
      ),
    );
  }
}

class _MonthView extends StatelessWidget {
  final HijriCalendar cal;
  final HijriMonth info;
  final HijriDate? today;
  const _MonthView({required this.cal, required this.info, required this.today});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final events = cal.monthOccasions(info.month, info.length);
    final all = [
      for (final e in cal.events)
        if (e.month == info.month) e,
    ]..sort((a, b) => a.dayIn(info.length).compareTo(b.dayIn(info.length)));
    final end = info.start.add(Duration(days: info.length - 1));
    // الأسبوع يبدأ بالسبت
    const order = [6, 7, 1, 2, 3, 4, 5];
    final lead = order.indexOf(info.start.weekday);
    final todayDay = today?.month == info.month ? today!.day : null;

    return ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 28), children: [
      DepthCard(
        gradient: emeraldGradient,
        borderColor: NibrasColors.gold,
        child: Column(children: [
          Text('${s.hMonth(info.month)} ${cal.year} ${s.t('ah')}',
              style: const TextStyle(
                  color: NibrasColors.goldLight, fontSize: 22, fontWeight: FontWeight.w900)),
          Text(
              '${info.start.day} ${s.gMonth(info.start.month)} – ${end.day} ${s.gMonth(end.month)} ${end.year}',
              style: const TextStyle(color: Colors.white, fontSize: 14)),
          if (!info.confirmed &&
              !(today != null &&
                  HijriOffset.instance.settled(cal.year, info.month,
                      todayYear: today!.year, todayMonth: today!.month)))
            Text(s.t('calExpected'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12)),
        ]),
      ),
      const SizedBox(height: 10),
      Row(children: [
        for (final w in order)
          Expanded(
            child: Text(s.weekday(w).characters.take(lang3(s)).toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(color: NibrasColors.goldLight, fontWeight: FontWeight.w700)),
          ),
      ]),
      const SizedBox(height: 6),
      GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 5,
        crossAxisSpacing: 5,
        childAspectRatio: 0.78,
        children: [
          for (var i = 0; i < lead; i++) const SizedBox(),
          for (var d = 1; d <= info.length; d++)
            _DayCell(
              day: d,
              greg: info.start.add(Duration(days: d - 1)),
              isToday: d == todayDay,
              events: events[d] ?? const [],
              onTap: () => _showDay(context, d, events[d] ?? const []),
            ),
        ],
      ),
      const SizedBox(height: 14),
      for (final e in all) ...[
        DepthCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 40,
              alignment: Alignment.center,
              child: Text('${e.dayIn(info.length)}',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w900, color: NibrasColors.emerald)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.t(e.type),
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w800, color: typeColor(e.type))),
                Text(e.textFor(s.lang), style: const TextStyle(fontWeight: FontWeight.w600)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 8),
      ],
      Text(s.t('calSource'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xAAFFFFFF), fontSize: 12)),
    ]);
  }

  /// أول 3 أحرف من اسم اليوم بالعربي والفارسي والكردي تكفي لتمييزه، وغيرها أول حرفين
  static int lang3(S s) => const ['ar', 'fa', 'ckb'].contains(s.lang) ? 3 : 2;

  void _showDay(BuildContext context, int d, List<HijriEvent> evs) {
    final s = S.of(context);
    final greg = info.start.add(Duration(days: d - 1));
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('$d ${s.hMonth(info.month)} ${cal.year}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: NibrasColors.emerald)),
          Text('${s.weekday(greg.weekday)} ${greg.day} ${s.gMonth(greg.month)} ${greg.year}',
              textAlign: TextAlign.center),
          const SizedBox(height: 10),
          if (evs.isEmpty) Text(s.t('calNoEvents'), textAlign: TextAlign.center),
          for (final e in evs)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text('${s.t(e.type)} · ${e.textFor(s.lang)}',
                  style: TextStyle(fontWeight: FontWeight.w700, color: typeColor(e.type))),
            ),
        ]),
      ),
    );
  }
}

Color typeColor(String type) => switch (type) {
      'eid' => const Color(0xFF9A7A12),
      'wiladah' => NibrasColors.emerald,
      'shahadah' || 'wafat' => const Color(0xFF6B2C2C),
      _ => const Color(0xFF555555),
    };

class _DayCell extends StatelessWidget {
  final int day;
  final DateTime greg;
  final bool isToday;
  final List<HijriEvent> events;
  final VoidCallback onTap;
  const _DayCell(
      {required this.day, required this.greg, required this.isToday, required this.events, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ev = events.isEmpty ? null : events.first;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: isToday ? goldGradient : null,
          color: isToday ? null : const Color(0xFFFFFDF7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: ev != null ? typeColor(ev.type) : const Color(0x66C9A227), width: ev != null ? 2 : 1),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$day',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: NibrasColors.emerald)),
          Text('${greg.day}/${greg.month}',
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontSize: 9.5, color: Color(0xFF777777))),
          if (ev != null) Icon(Icons.circle, size: 6, color: typeColor(ev.type)),
        ]),
      ),
    );
  }
}
