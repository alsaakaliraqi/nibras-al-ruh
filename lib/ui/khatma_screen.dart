import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/hijri_calendar.dart';
import '../l10n/strings.dart';
import 'prayer_view.dart';
import 'quran_screen.dart';
import 'theme.dart';

/// ختمات القرآن: القرآن موزّع على ثلاثين جزءاً، يعلّم المستخدم ما قرأه حتى تتمّ الختمة.
/// في شهر رمضان يظهر «ورد اليوم» بحسب يوم الشهر. كل شيء محفوظ على الجهاز فقط.
class KhatmaScreen extends StatefulWidget {
  const KhatmaScreen({super.key});
  @override
  State<KhatmaScreen> createState() => _KhatmaScreenState();
}

class _KhatmaScreenState extends State<KhatmaScreen> {
  static const _doneKey = 'khatma_done', _countKey = 'khatma_count';
  SharedPreferences? _p;
  Set<int> _done = {};
  int _completed = 0;
  int? _ramadanDay;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      _p = p;
      if (!mounted) return;
      setState(() {
        _done = {for (final v in p.getStringList(_doneKey) ?? const <String>[]) ?int.tryParse(v)};
        _completed = p.getInt(_countKey) ?? 0;
      });
    });
    HijriCalendar.load().then((c) {
      final h = c.toHijri(DateTime.now());
      if (mounted && h != null && h.month == 9) setState(() => _ramadanDay = h.day.clamp(1, 30));
    });
  }

  Future<void> _save() async =>
      _p?.setStringList(_doneKey, [for (final j in _done.toList()..sort()) '$j']);

  Future<void> _toggle(int juz, {bool? to}) async {
    final s = S.of(context);
    final mark = to ?? !_done.contains(juz);
    setState(() => mark ? _done.add(juz) : _done.remove(juz));
    HapticFeedback.selectionClick();
    await _save();
    if (mark && _done.length == 30 && mounted) {
      HapticFeedback.mediumImpact();
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.auto_awesome, color: NibrasColors.gold, size: 40),
          title: Text(s.t('kCompleted'), textAlign: TextAlign.center),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(s.t('kNew')),
            ),
          ],
        ),
      );
      setState(() {
        _completed++;
        _done = {};
      });
      await _p?.setInt(_countKey, _completed);
      await _save();
    }
  }

  void _openJuz(int juz) => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => JuzScreen(juz: juz, onDone: () => _toggle(juz, to: true))));

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final progress = _done.length / 30;
    return NibrasPage(
      title: s.t('secKhatmat'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: [
          // ───── تقدّم الختمة الحالية ─────
          DepthCard(
            gradient: emeraldGradient,
            borderColor: NibrasColors.gold,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(s.t('kKhatmaNo', n: _completed + 1),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: NibrasColors.goldLight, fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 12,
                  backgroundColor: const Color(0x33FFFFFF),
                  color: NibrasColors.gold,
                ),
              ),
              const SizedBox(height: 8),
              Text(s.t('kProgress', n: _done.length),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              if (_completed > 0)
                Text(s.t('kCompletedCount', n: _completed),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12.5)),
            ]),
          ),
          // ───── ورد اليوم في رمضان ─────
          if (_ramadanDay != null) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => _openJuz(_ramadanDay!),
              child: DepthCard(
                gradient: goldGradient,
                borderColor: const Color(0xFFFFF1B8),
                child: Row(children: [
                  const Icon(Icons.nightlight_round, color: NibrasColors.emeraldDark),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(s.t('kToday', n: _ramadanDay),
                        style: const TextStyle(
                            color: NibrasColors.emeraldDark,
                            fontWeight: FontWeight.w900,
                            fontSize: 16)),
                  ),
                  Icon(s.rtl ? Icons.chevron_left : Icons.chevron_right,
                      color: NibrasColors.emeraldDark),
                ]),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(s.t('kMarkHint'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xAAFFFFFF), fontSize: 12)),
          const SizedBox(height: 10),
          // ───── الأجزاء الثلاثون ─────
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 120,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.05,
            ),
            itemCount: 30,
            itemBuilder: (context, i) {
              final juz = i + 1;
              final done = _done.contains(juz);
              final today = juz == _ramadanDay;
              return GestureDetector(
                onTap: () => _openJuz(juz),
                onLongPress: () => _toggle(juz),
                child: DepthCard(
                  gradient: done ? goldGradient : emeraldGradient,
                  borderColor: today ? Colors.white : NibrasColors.gold,
                  padding: const EdgeInsets.all(6),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(done ? Icons.check_circle : Icons.menu_book,
                        color: done ? NibrasColors.emeraldDark : NibrasColors.goldLight),
                    const SizedBox(height: 4),
                    Text(s.t('kJuz', n: juz),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: done ? NibrasColors.emeraldDark : Colors.white)),
                  ]),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
