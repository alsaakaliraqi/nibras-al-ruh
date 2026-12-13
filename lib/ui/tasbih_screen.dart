import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/strings.dart';
import 'prayer_view.dart';
import 'theme.dart';

/// ذكر في المسبحة: النص العربي، والعدد (0 = بلا حد)
class Dhikr {
  final String text;
  final int target;
  const Dhikr(this.text, this.target);
}

/// تسبيح السيدة الزهراء (ع): التكبير 34، ثم التحميد 33، ثم التسبيح 33
const zahraSteps = [
  Dhikr('اللهُ أكبَرُ', 34),
  Dhikr('الحَمدُ للهِ', 33),
  Dhikr('سُبحانَ اللهِ', 33),
];

/// أذكار المسبحة الحرة
const freeDhikrs = [
  Dhikr('سُبحانَ اللهِ', 0),
  Dhikr('الحَمدُ للهِ', 0),
  Dhikr('لا إلهَ إلاّ اللهُ', 0),
  Dhikr('اللهُ أكبَرُ', 0),
  Dhikr('أستَغفِرُ اللهَ وَأتوبُ إلَيهِ', 0),
  Dhikr('اللهُمَّ صَلِّ عَلى مُحَمَّدٍ وَآلِ مُحَمَّدٍ', 0),
  Dhikr('لا حَولَ وَلا قُوَّةَ إلاّ بِاللهِ', 0),
];

/// المسبحة: تسبيح الزهراء (ع) بمراحله، أو عدّاد حر لذكر يختاره المستخدم مع هدف اختياري
class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});
  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  static const _targets = [0, 33, 100, 1000];
  bool _zahra = true;
  int _step = 0; // مرحلة تسبيح الزهراء
  int _count = 0;
  int _free = 0; // الذكر المختار في العدّاد الحر
  int _target = 33;
  int _total = 0; // مجموع كل الأذكار، محفوظ على الجهاز
  bool _done = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _total = p.getInt('tasbih_total') ?? 0);
    });
  }

  Dhikr get _dhikr => _zahra ? zahraSteps[_step] : freeDhikrs[_free];
  int get _goal => _zahra ? _dhikr.target : _target;

  Future<void> _tap() async {
    if (_done) return;
    HapticFeedback.selectionClick();
    setState(() {
      _count++;
      _total++;
    });
    (await SharedPreferences.getInstance()).setInt('tasbih_total', _total);
    if (_goal > 0 && _count >= _goal) {
      HapticFeedback.heavyImpact();
      setState(() {
        if (_zahra && _step < zahraSteps.length - 1) {
          _step++;
          _count = 0;
        } else {
          _done = _zahra;
          if (!_zahra) _count = 0; // العدّاد الحر يبدأ دورة جديدة
        }
      });
    }
  }

  void _reset() => setState(() {
        _count = 0;
        _step = 0;
        _done = false;
      });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return NibrasPage(
      title: s.t('secTasbih'),
      actions: [
        IconButton(
            tooltip: s.t('tsReset'),
            icon: const Icon(Icons.restart_alt, color: NibrasColors.goldLight),
            onPressed: _reset),
      ],
      child: ListView(padding: const EdgeInsets.all(16), children: [
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: true, label: Text(s.t('tsZahra'))),
            ButtonSegment(value: false, label: Text(s.t('tsFree'))),
          ],
          selected: {_zahra},
          onSelectionChanged: (v) => setState(() {
            _zahra = v.first;
            _reset();
          }),
          style: ButtonStyle(
            backgroundColor: WidgetStateProperty.resolveWith(
                (st) => st.contains(WidgetState.selected) ? NibrasColors.gold : Colors.white),
          ),
        ),
        const SizedBox(height: 12),
        if (!_zahra) ...[
          DepthCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: DropdownButton<int>(
              isExpanded: true,
              underline: const SizedBox(),
              value: _free,
              items: [
                for (var i = 0; i < freeDhikrs.length; i++)
                  DropdownMenuItem(
                      value: i,
                      child: Text(freeDhikrs[i].text,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(fontFamily: 'Amiri', fontSize: 18))),
              ],
              onChanged: (v) => setState(() {
                _free = v!;
                _count = 0;
              }),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
            for (final t in _targets)
              ChoiceChip(
                label: Text(t == 0 ? s.t('tsNoLimit') : '$t'),
                selected: _target == t,
                selectedColor: NibrasColors.gold,
                onSelected: (_) => setState(() {
                  _target = t;
                  _count = 0;
                }),
              ),
          ]),
          const SizedBox(height: 8),
        ],
        if (_zahra)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < zahraSteps.length; i++)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: i < _step || _done
                        ? NibrasColors.gold
                        : i == _step
                            ? Colors.white
                            : const Color(0x33FFFFFF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('${zahraSteps[i].target}',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: NibrasColors.emeraldDark)),
                ),
            ]),
          ),
        GestureDetector(
          onTap: _tap,
          child: AspectRatio(
            aspectRatio: 1,
            child: Container(
              margin: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: goldGradient,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: depthShadow(strength: 1.2),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(_done ? s.t('tsDone') : _dhikr.text,
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: NibrasColors.emeraldDark)),
                ),
                const SizedBox(height: 8),
                Text(_goal > 0 ? '$_count / $_goal' : '$_count',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w900,
                        color: NibrasColors.emeraldDark,
                        fontFeatures: [FontFeature.tabularFigures()])),
              ]),
            ),
          ),
        ),
        Text('${s.t('tsTotal')}: $_total',
            textAlign: TextAlign.center,
            style: const TextStyle(color: NibrasColors.goldLight, fontSize: 15)),
      ]),
    );
  }
}
