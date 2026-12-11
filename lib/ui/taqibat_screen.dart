import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../data/taqibat.dart';
import '../l10n/strings.dart';
import '../services/favorites.dart';
import 'prayer_view.dart';
import 'theme.dart';

/// صفحة تعقيبات الصلاة: أقسام (العامة، الصبح، الظهر، العصر، المغرب، العشاء)،
/// الأدعية بالعربية كما تُقرأ، والتعليمات بلغة التطبيق، مع عدّاد للأذكار المكررة.
class TaqibatScreen extends StatefulWidget {
  /// القسم الذي يُفتح أولاً (مثلاً من إشعار الصلاة)
  final String initial;
  const TaqibatScreen({super.key, this.initial = 'general'});

  static const favId = 'section:taqibat';

  @override
  State<TaqibatScreen> createState() => _TaqibatScreenState();
}

class _TaqibatScreenState extends State<TaqibatScreen> {
  static Future<Taqibat>? _cache;
  late final Future<Taqibat> _data = _cache ??= Taqibat.load();
  final Map<String, int> _counts = {};

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final start = Taqibat.order.indexOf(widget.initial).clamp(0, Taqibat.order.length - 1);
    return DefaultTabController(
      length: Taqibat.order.length,
      initialIndex: start,
      child: NibrasPage(
        title: s.t('secTaqibat'),
        actions: [
          ListenableBuilder(
            listenable: Favorites.instance,
            builder: (context, _) {
              final fav = Favorites.instance.contains(TaqibatScreen.favId);
              return IconButton(
                tooltip: s.t(fav ? 'favRemoved' : 'favAdded'),
                icon: Icon(fav ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: NibrasColors.goldLight),
                onPressed: () => Favorites.instance.toggle(TaqibatScreen.favId),
              );
            },
          ),
        ],
        child: FutureBuilder<Taqibat>(
          future: _data,
          builder: (context, snap) {
            if (!snap.hasData) {
              return const Center(
                  child: CircularProgressIndicator(color: NibrasColors.goldLight));
            }
            final byId = {for (final sec in snap.data!.sections) sec.id: sec};
            return Column(children: [
              Container(
                color: NibrasColors.emeraldDark,
                child: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.center,
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    gradient: goldGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: depthShadow(tint: NibrasColors.gold, strength: 0.7),
                  ),
                  indicatorPadding: const EdgeInsets.symmetric(vertical: 6),
                  labelColor: NibrasColors.emeraldDark,
                  unselectedLabelColor: Colors.white70,
                  labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  tabs: [
                    for (final id in Taqibat.order)
                      Tab(
                          child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(s.t(Taqibat.titleKey(id))),
                      )),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(children: [
                  for (final id in Taqibat.order) _sectionList(s, byId[id]!),
                ]),
              ),
            ]);
          },
        ),
      ),
    );
  }

  Widget _sectionList(S s, TaqibSection sec) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        if (s.lang != 'ar')
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(s.t('tqArabicNote'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: NibrasColors.goldLight, fontSize: 13)),
          ),
        for (var i = 0; i < sec.items.length; i++) ...[
          sec.items[i].isDua
              ? DuaCard(
                  item: sec.items[i],
                  count: _counts['${sec.id}:$i'] ?? 0,
                  onCount: (v) => setState(() => _counts['${sec.id}:$i'] = v),
                )
              : NoteCard(text: sec.items[i].text),
          const SizedBox(height: 12),
        ],
        Text(s.t('tqSource'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xAAFFFFFF), fontSize: 12)),
      ],
    );
  }
}

/// بطاقة دعاء: التعليمة فوق، النص العربي بخط أميري، وعدّاد إذا كان للدعاء تكرار
class DuaCard extends StatelessWidget {
  final TaqibItem item;
  final int count;
  final ValueChanged<int> onCount;

  /// تكبير/تصغير نص الدعاء (1 = الحجم الافتراضي)
  final double scale;
  const DuaCard(
      {super.key,
      required this.item,
      required this.count,
      required this.onCount,
      this.scale = 1});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final n = item.repeat;
    final done = n != null && count >= n;
    // بالعربية تظهر التعليمة الأصلية من المفاتيح، وباللغات الأخرى ترجمتها
    final instr = s.lang == 'ar'
        ? (item.instr ?? (item.step == null ? null : s.t(item.step!)))
        : (item.step == null ? null : s.t(item.step!));

    final card = DepthCard(
      borderColor: done ? NibrasColors.gold : const Color(0x66C9A227),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (instr != null || n != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: instr == null
                    ? const SizedBox.shrink()
                    : Text(instr,
                        style: const TextStyle(
                            color: Color(0xFF9A7A12),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700)),
              ),
              if (n != null)
                Container(
                  margin: const EdgeInsetsDirectional.only(start: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: emeraldGradient,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(s.t('tqTimes', n: '$n'),
                      style: const TextStyle(
                          color: NibrasColors.goldLight,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800)),
                ),
            ]),
          ),
        // نص الدعاء: عربي دائماً ومن اليمين لليسار
        Directionality(
          textDirection: TextDirection.rtl,
          child: Text(item.text,
              textAlign: TextAlign.start,
              style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 22 * scale,
                  height: 1.9,
                  color: NibrasColors.charcoal)),
        ),
        if (n != null) ...[
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (count / n).clamp(0, 1).toDouble(),
                  minHeight: 8,
                  backgroundColor: const Color(0x22000000),
                  color: done ? NibrasColors.gold : NibrasColors.emerald,
                ),
              ),
            ),
            const SizedBox(width: 10),
            if (done)
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.check_circle, color: NibrasColors.gold, size: 20),
                const SizedBox(width: 4),
                Text(s.t('tqDone'),
                    style: const TextStyle(
                        color: NibrasColors.emerald, fontWeight: FontWeight.w800)),
              ])
            else
              Text('$count / $n',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                      color: NibrasColors.emerald,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()])),
            IconButton(
              tooltip: s.t('tqReset'),
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.restart_alt, color: NibrasColors.emerald, size: 20),
              onPressed: count == 0 ? null : () => onCount(0),
            ),
          ]),
          if (count == 0)
            Text(s.t('tqTapCount'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0x99000000), fontSize: 11.5)),
        ],
      ]),
    );

    if (n == null) return card;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (done) return;
        final next = count + 1;
        if (next >= n) {
          HapticFeedback.mediumImpact();
        } else {
          HapticFeedback.selectionClick();
        }
        onCount(next);
      },
      child: card,
    );
  }
}

/// ملاحظة (رواية أو طريقة أداء) تنفتح وتنسد حتى لا تزحم الصفحة
class NoteCard extends StatelessWidget {
  final String text;

  /// false: يظهر النص مباشرة بلا طيّ (لأعمال الأيام حيث الملاحظة هي العمل نفسه)
  final bool collapsible;

  /// تكبير/تصغير النص (1 = الحجم الافتراضي)
  final double scale;
  const NoteCard({super.key, required this.text, this.collapsible = true, this.scale = 1});
  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final body = Directionality(
      textDirection: TextDirection.rtl,
      child: Text(text,
          style: TextStyle(
              fontFamily: 'Amiri', fontSize: 17 * scale, height: 1.8, color: Colors.white)),
    );
    if (!collapsible) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: const Color(0x22FFFFFF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x66C9A227)),
        ),
        child: body,
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: const Color(0x22FFFFFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x66C9A227)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          iconColor: NibrasColors.goldLight,
          collapsedIconColor: NibrasColors.goldLight,
          leading: const Icon(Icons.info_outline, color: NibrasColors.goldLight),
          title: Text(s.t('tqNote'),
              style: const TextStyle(
                  color: NibrasColors.goldLight, fontWeight: FontWeight.w700, fontSize: 14)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          children: [body],
        ),
      ),
      ),
    );
  }
}
