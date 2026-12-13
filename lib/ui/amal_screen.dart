import 'ref_links.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/amal.dart';
import '../data/hijri_calendar.dart';
import '../data/hijri_offset.dart';
import '../data/taqibat.dart';
import '../l10n/strings.dart';
import 'prayer_view.dart';
import 'taqibat_screen.dart';
import 'theme.dart';

/// أعمال الليالي والأيام: الأشهر الهجرية، ثم أيام الشهر واليوم الحالي مميّز، ثم أعمال الليلة واليوم.
class AmalMonthsScreen extends StatefulWidget {
  const AmalMonthsScreen({super.key});
  @override
  State<AmalMonthsScreen> createState() => _AmalMonthsScreenState();
}

class _AmalMonthsScreenState extends State<AmalMonthsScreen> {
  Future<HijriCalendar> _cal = HijriCalendar.load();

  void _reload() => setState(() => _cal = HijriCalendar.load());

  @override
  void initState() {
    super.initState();
    HijriOffset.instance.addListener(_reload);
  }

  @override
  void dispose() {
    HijriOffset.instance.removeListener(_reload);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return NibrasPage(
      title: s.t('secAmal'),
      child: FutureBuilder<HijriCalendar>(
        future: _cal,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator(color: NibrasColors.goldLight));
          }
          final cal = snap.data!;
          final today = cal.toHijri(DateTime.now());
          return GridView.builder(
            padding: const EdgeInsets.all(14),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 180,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.25,
            ),
            itemCount: 12,
            itemBuilder: (context, i) {
              final m = i + 1;
              final current = today?.month == m;
              final ready = AmalMonth.available.contains(m);
              return GestureDetector(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => AmalMonthScreen(calendar: cal, month: m))),
                child: DepthCard(
                  gradient: current ? goldGradient : emeraldGradient,
                  borderColor: current ? const Color(0xFFFFF1B8) : NibrasColors.gold,
                  padding: const EdgeInsets.all(8),
                  // أسماء الأشهر الطويلة (مثل Jumada al-Akhirah) تصغر لتتسع
                  child: FittedBox(
                   fit: BoxFit.scaleDown,
                   child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(s.hMonth(m),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: current ? NibrasColors.emeraldDark : Colors.white)),
                    const SizedBox(height: 4),
                    if (current)
                      Text(s.t('today'),
                          style: const TextStyle(
                              color: NibrasColors.emeraldDark, fontWeight: FontWeight.w700))
                    else if (!ready)
                      Text(s.t('soon'),
                          style: const TextStyle(color: Color(0x99FFFFFF), fontSize: 12)),
                  ]),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// أيام الشهر: اليوم الحالي بإطار ذهبي، والأيام التي لها أعمال عليها علامة، والمناسبات ظاهرة
class AmalMonthScreen extends StatefulWidget {
  final HijriCalendar calendar;
  final int month;
  const AmalMonthScreen({super.key, required this.calendar, required this.month});
  @override
  State<AmalMonthScreen> createState() => _AmalMonthScreenState();
}

class _AmalMonthScreenState extends State<AmalMonthScreen> {
  late final Future<AmalMonth?> _amal = AmalMonth.load(widget.month);

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final cal = widget.calendar;
    final info = cal.months.where((m) => m.month == widget.month).firstOrNull;
    final length = info?.length ?? 30;
    final today = cal.toHijri(DateTime.now());
    final todayDay = today?.month == widget.month ? today!.day : null;
    final events = cal.monthOccasions(widget.month, length);
    return NibrasPage(
      title: '${s.hMonth(widget.month)} ${cal.year} ${s.t('ah')}',
      child: FutureBuilder<AmalMonth?>(
        future: _amal,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: NibrasColors.goldLight));
          }
          final amal = snap.data;
          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
            children: [
              if (amal == null || !amal.complete)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(s.t('amPreparing'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: NibrasColors.goldLight, fontSize: 13)),
                ),
              if (amal != null && amal.general.isNotEmpty) ...[
                GestureDetector(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => AmalItemsScreen(
                          title: s.t('amGeneral'),
                          sections: [(s.t('amGeneral'), amal.general)]))),
                  child: DepthCard(
                    gradient: goldGradient,
                    borderColor: const Color(0xFFFFF1B8),
                    child: Row(children: [
                      const Icon(Icons.auto_awesome, color: NibrasColors.emeraldDark),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(s.t('amGeneral'),
                            style: const TextStyle(
                                color: NibrasColors.emeraldDark,
                                fontWeight: FontWeight.w900,
                                fontSize: 16)),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 76,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.82,
                ),
                itemCount: length,
                itemBuilder: (context, i) {
                  final d = i + 1;
                  final isToday = d == todayDay;
                  final hasAmal = amal?.forDay(d, length) != null;
                  final dayEvents = events[d] ?? const <HijriEvent>[];
                  return GestureDetector(
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => AmalDayScreen(
                            month: widget.month,
                            day: d,
                            length: length,
                            amal: amal,
                            events: dayEvents))),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: isToday ? goldGradient : null,
                        color: isToday ? null : const Color(0xFFFFFDF7),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: isToday ? Colors.white : const Color(0x66C9A227),
                            width: isToday ? 2.5 : 1),
                        boxShadow: depthShadow(strength: isToday ? 1 : 0.5),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('$d',
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: isToday ? NibrasColors.emeraldDark : NibrasColors.emerald)),
                        if (isToday)
                          Text(s.t('today'),
                              style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: NibrasColors.emeraldDark)),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          if (hasAmal)
                            Icon(Icons.star_rounded,
                                size: 14,
                                color: isToday ? NibrasColors.emeraldDark : NibrasColors.gold),
                          if (dayEvents.isNotEmpty)
                            const Icon(Icons.auto_awesome, size: 13, color: Color(0xFF9A7A12)),
                        ]),
                      ]),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

/// أعمال يوم واحد: المناسبة إن وُجدت، ثم أعمال الليلة (التي تسبق اليوم) وأعمال النهار
class AmalDayScreen extends StatelessWidget {
  final int month, day, length;
  final AmalMonth? amal;
  final List<HijriEvent> events;
  const AmalDayScreen(
      {super.key,
      required this.month,
      required this.day,
      this.length = 30,
      this.amal,
      this.events = const []});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final d = amal?.forDay(day, length);
    final sections = <(String, List<TaqibItem>)>[
      if (d != null && d.night.isNotEmpty) (s.t('amNight'), d.night),
      if (d != null && d.day.isNotEmpty) (s.t('amDay'), d.day),
    ];
    return AmalItemsScreen(
      title: '$day ${s.hMonth(month)}',
      sections: sections,
      header: events.isEmpty
          ? null
          : DepthCard(
              gradient: emeraldGradient,
              borderColor: NibrasColors.gold,
              child: Column(children: [
                for (final (i, e) in events.indexed) ...[
                  if (i > 0) const Divider(color: Color(0x55F3E2A0), height: 18),
                  Row(children: [
                    const Icon(Icons.auto_awesome, color: NibrasColors.goldLight),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('${s.t(e.type)} · ${e.textFor(s.lang)}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ],
              ]),
            ),
      emptyText: s.t('amNone'),
    );
  }
}

/// صفحة عرض أعمال بأقسام (بنفس بطاقات التعقيبات: الدعاء بالعربية، والعدّاد، والملاحظات)
class AmalItemsScreen extends StatefulWidget {
  final String title;
  final List<(String, List<TaqibItem>)> sections;
  final Widget? header;
  final String? emptyText;
  const AmalItemsScreen(
      {super.key, required this.title, required this.sections, this.header, this.emptyText});
  @override
  State<AmalItemsScreen> createState() => _AmalItemsScreenState();
}

class _AmalItemsScreenState extends State<AmalItemsScreen> {
  final Map<String, int> _counts = {};

  /// حجم نص الأدعية والملاحظات، محفوظ بين الجلسات
  static const _scaleKey = 'amal_text_scale';
  double _scale = 1;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _scale = p.getDouble(_scaleKey) ?? 1);
    });
  }

  Future<void> _setScale(double v) async {
    setState(() => _scale = (v * 10).round().clamp(7, 18) / 10);
    (await SharedPreferences.getInstance()).setDouble(_scaleKey, _scale);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return NibrasPage(
      title: widget.title,
      actions: widget.sections.isEmpty
          ? null
          : [
              IconButton(
                tooltip: s.t('qFontSize'),
                icon: const Icon(Icons.text_decrease, color: NibrasColors.goldLight),
                onPressed: _scale <= 0.7 ? null : () => _setScale(_scale - 0.1),
              ),
              IconButton(
                tooltip: s.t('qFontSize'),
                icon: const Icon(Icons.text_increase, color: NibrasColors.goldLight),
                onPressed: _scale >= 1.8 ? null : () => _setScale(_scale + 0.1),
              ),
            ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: [
          if (widget.header != null) ...[widget.header!, const SizedBox(height: 12)],
          if (s.lang != 'ar' && widget.sections.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(s.t('tqArabicNote'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: NibrasColors.goldLight, fontSize: 13)),
            ),
          if (widget.sections.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(widget.emptyText ?? '',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: NibrasColors.goldLight, fontSize: 16)),
            ),
          for (var si = 0; si < widget.sections.length; si++) ...[
            // قسم بلا عنوان (مثل صفحة دعاء واحد) لا يُعرض له رأس
            if (widget.sections[si].$1.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                Icon(si == 0 && widget.sections[si].$1 == s.t('amNight')
                        ? Icons.nights_stay
                        : Icons.wb_sunny,
                    color: NibrasColors.goldLight),
                const SizedBox(width: 8),
                Text(widget.sections[si].$1,
                    style: const TextStyle(
                        color: NibrasColors.goldLight, fontSize: 19, fontWeight: FontWeight.w900)),
              ]),
            ),
            if (widget.sections[si].$1 == s.t('amNight'))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(s.t('amNightHint'),
                    style: const TextStyle(color: Color(0xAAFFFFFF), fontSize: 12)),
              ),
            for (var i = 0; i < widget.sections[si].$2.length; i++) ...[
              widget.sections[si].$2[i].isDua
                  ? DuaCard(
                      item: widget.sections[si].$2[i],
                      count: _counts['$si:$i'] ?? 0,
                      onCount: (v) => setState(() => _counts['$si:$i'] = v),
                      scale: _scale,
                    )
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      NoteCard(
                          text: widget.sections[si].$2[i].text, collapsible: false, scale: _scale),
                      if (widget.sections[si].$2[i].refs.isNotEmpty)
                        RefLinks(refs: widget.sections[si].$2[i].refs),
                    ]),
              const SizedBox(height: 12),
            ],
          ],
          if (widget.sections.isNotEmpty)
            Text(s.t('tqSource'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xAAFFFFFF), fontSize: 12)),
        ],
      ),
    );
  }
}
