import 'package:material_ui/material_ui.dart';

import '../data/hijri_calendar.dart';
import '../data/hijri_offset.dart';
import '../l10n/strings.dart';
import 'prayer_view.dart';
import 'theme.dart';

/// نص التعديل: «بدون تعديل» أو «+1 يوم»
String offsetLabel(S s, int v) =>
    v == 0 ? s.t('hijriAdjNone') : s.t('hijriAdjDays', n: v > 0 ? '+$v' : '$v');

/// صفحة تعديل التاريخ الهجري (تنفتح بالضغط على التاريخ بالرئيسية): − و + مع معاينة فورية،
/// وزر «مطابق» يؤكد بداية الشهر الحالي حسب مرجع المستخدم فتختفي كلمة «متوقع»
class HijriOffsetScreen extends StatefulWidget {
  const HijriOffsetScreen({super.key});
  @override
  State<HijriOffsetScreen> createState() => _HijriOffsetScreenState();
}

class _HijriOffsetScreenState extends State<HijriOffsetScreen> {
  Future<HijriCalendar> _cal = HijriCalendar.load();

  Future<void> _set(int v) async {
    await HijriOffset.instance.set(v);
    setState(() => _cal = HijriCalendar.load());
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final v = HijriOffset.instance.value;
    Widget btn(IconData i, VoidCallback? f) => IconButton.filled(
          onPressed: f,
          iconSize: 30,
          style: IconButton.styleFrom(
              backgroundColor: NibrasColors.gold, foregroundColor: NibrasColors.emeraldDark),
          icon: Icon(i),
        );
    return NibrasPage(
      title: s.t('hijriAdj'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        DepthCard(
          gradient: emeraldGradient,
          borderColor: NibrasColors.gold,
          child: Column(children: [
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                btn(Icons.remove, v <= HijriOffset.min ? null : () => _set(v - 1)),
                SizedBox(
                  width: 150,
                  child: Text(offsetLabel(s, v),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: NibrasColors.goldLight, fontSize: 22, fontWeight: FontWeight.w900)),
                ),
                btn(Icons.add, v >= HijriOffset.max ? null : () => _set(v + 1)),
              ]),
            ),
            const SizedBox(height: 14),
            FutureBuilder<HijriCalendar>(
              future: _cal,
              builder: (context, snap) {
                final cal = snap.data;
                final h = cal?.toHijri(DateTime.now());
                if (cal == null || h == null) return const SizedBox(height: 48);
                final m = cal.months.firstWhere((x) => x.month == h.month);
                final st = m.start;
                const style = TextStyle(color: Colors.white, fontSize: 16, height: 1.7);
                final done = HijriOffset.instance
                    .settled(h.year, h.month, todayYear: h.year, todayMonth: h.month);
                return Column(children: [
                  Text('${s.t('today')}: ${h.day} ${s.hMonth(h.month)} ${h.year} ${s.t('ah')}',
                      style: style.copyWith(fontWeight: FontWeight.w800)),
                  Text(
                      '${s.t('hijriMonthStart')}: ${s.weekday(st.weekday)} ${st.day} ${s.gMonth(st.month)}',
                      style: style),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: done
                        ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            const Icon(Icons.check_circle, color: NibrasColors.goldLight),
                            const SizedBox(width: 6),
                            Text(s.t('hijriMatched'),
                                style: const TextStyle(
                                    color: NibrasColors.goldLight, fontWeight: FontWeight.w800)),
                          ])
                        : FilledButton.icon(
                            style: FilledButton.styleFrom(
                                backgroundColor: NibrasColors.gold,
                                foregroundColor: NibrasColors.emeraldDark,
                                padding: const EdgeInsets.symmetric(vertical: 12)),
                            onPressed: () async {
                              await HijriOffset.instance.ack(h.year, h.month);
                              if (context.mounted) Navigator.of(context).maybePop();
                            },
                            icon: const Icon(Icons.check),
                            label: Text(s.t('hijriMatch'),
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                          ),
                  ),
                ]);
              },
            ),
          ]),
        ),
        const SizedBox(height: 12),
        if (v != 0)
          TextButton.icon(
            onPressed: () => _set(0),
            icon: const Icon(Icons.restart_alt, color: NibrasColors.goldLight),
            label: Text(s.t('hijriAdjReset'),
                style: const TextStyle(color: NibrasColors.goldLight, fontWeight: FontWeight.w700)),
          ),
        const SizedBox(height: 8),
        Text(s.t('hijriAdjHint'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 14, height: 1.6)),
      ]),
    );
  }
}
