import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/quran.dart';
import '../l10n/strings.dart';
import '../services/favorites.dart';
import 'prayer_view.dart';
import 'theme.dart';

/// علامة القراءة: يضعها المستخدم بالضغط على رقم الآية، و«متابعة القراءة» ترجعه إليها.
class QuranBookmark {
  static const _sura = 'quran_bm_sura', _aya = 'quran_bm_aya';
  static final changes = ValueNotifier<int>(0);

  static Future<(int, int)?> get() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getInt(_sura), a = p.getInt(_aya);
    return s == null || a == null ? null : (s, a);
  }

  static Future<void> set(int sura, int aya) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_sura, sura);
    await p.setInt(_aya, aya);
    changes.value++;
  }
}

/// نص الآيات متصلاً، وبعد كل آية علامة ۝ ورقمها؛ الضغط على الرقم يضع علامة القراءة.
/// يعيد النص ومواضع بداية كل آية فيه (للانتقال إلى آية العلامة).
(TextSpan, Map<int, int>) ayatSpan({
  required Quran quran,
  required AyaRange range,
  required (int, int)? bookmark,
  required TapGestureRecognizer Function(int sura, int aya) onTap,
}) {
  final spans = <InlineSpan>[];
  final starts = <int, int>{};
  var pos = 0;
  for (var i = range.from; i <= range.to; i++) {
    starts[i] = pos;
    final text = quran.displayAya(range.sura, i);
    spans.add(TextSpan(text: text));
    pos += text.length;
    final marked = bookmark != null && bookmark.$1 == range.sura && bookmark.$2 == i;
    final number = ' ۝${Quran.arabicDigits(i)} ';
    spans.add(TextSpan(
      text: number,
      recognizer: onTap(range.sura, i),
      style: marked
          ? const TextStyle(
              color: Colors.white,
              backgroundColor: NibrasColors.gold,
              fontWeight: FontWeight.w700)
          : const TextStyle(color: Color(0xFF9A7A12)),
    ));
    pos += number.length;
  }
  return (TextSpan(children: spans), starts);
}

/// يحفظ مُعرِّفات الضغط ويتخلّص منها عند إغلاق الصفحة
class _TapCache {
  final _map = <String, TapGestureRecognizer>{};
  TapGestureRecognizer get(int sura, int aya, void Function() onTap) {
    final r = _map.putIfAbsent('$sura:$aya', TapGestureRecognizer.new);
    r.onTap = onTap;
    return r;
  }

  void dispose() {
    for (final r in _map.values) {
      r.dispose();
    }
  }
}

/// فهرس سور القرآن الكريم مع البحث ومتابعة القراءة. النص كامل داخل التطبيق ويعمل بلا إنترنت.
class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});
  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  late final Future<Quran> _quran = Quran.load();
  String _query = '';
  (int, int)? _bookmark;

  @override
  void initState() {
    super.initState();
    _loadBookmark();
    QuranBookmark.changes.addListener(_loadBookmark);
  }

  @override
  void dispose() {
    QuranBookmark.changes.removeListener(_loadBookmark);
    super.dispose();
  }

  Future<void> _loadBookmark() async {
    final b = await QuranBookmark.get();
    if (mounted) setState(() => _bookmark = b);
  }

  void _open(int sura, {int? aya}) => Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SuraScreen(sura: sura, scrollToAya: aya)));

  bool _matches(Sura s) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return s.index.toString() == q ||
        s.title.contains(q) ||
        s.tname.toLowerCase().replaceAll('-', ' ').contains(q.replaceAll('-', ' '));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return NibrasPage(
      title: s.t('secQuran'),
      child: FutureBuilder<Quran>(
        future: _quran,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: NibrasColors.goldLight));
          }
          final quran = snap.data!;
          final list = quran.suras.where(_matches).toList();
          final bm = _bookmark;
          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
            children: [
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: s.t('qSearch'),
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: const Color(0xFFFFFDF7),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              if (_query.isEmpty)
                bm == null
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(s.t('qBookmarkHint'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: NibrasColors.goldLight, fontSize: 13)),
                      )
                    : Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: GestureDetector(
                          onTap: () => _open(bm.$1, aya: bm.$2),
                          child: DepthCard(
                            gradient: emeraldGradient,
                            borderColor: NibrasColors.gold,
                            child: Row(children: [
                              const Icon(Icons.bookmark, color: NibrasColors.goldLight),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(s.t('qContinue'),
                                          style: const TextStyle(
                                              color: NibrasColors.goldLight,
                                              fontWeight: FontWeight.w800)),
                                      Text(s.t('qAya', n: bm.$2),
                                          style: const TextStyle(
                                              color: Color(0xCCFFFFFF), fontSize: 13)),
                                    ]),
                              ),
                              Text(quran.suras[bm.$1 - 1].title,
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(
                                      fontFamily: 'AmiriQuran',
                                      fontSize: 22,
                                      color: Colors.white)),
                            ]),
                          ),
                        ),
                      ),
              for (final sura in list) ...[
                _SuraTile(sura: sura, onTap: () => _open(sura.index)),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SuraTile extends StatelessWidget {
  final Sura sura;
  final VoidCallback onTap;
  const _SuraTile({required this.sura, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return GestureDetector(
      onTap: onTap,
      child: DepthCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: goldGradient,
              shape: BoxShape.circle,
              boxShadow: depthShadow(tint: NibrasColors.gold, strength: 0.6),
            ),
            child: Text('${sura.index}',
                style: const TextStyle(
                    color: NibrasColors.emeraldDark, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (!s.rtl)
                Text(sura.tname,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: NibrasColors.emerald)),
              Text(
                  '${s.t(sura.meccan ? 'qMeccan' : 'qMedinan')} · ${s.t('qAyahs', n: sura.ayas)}',
                  style: const TextStyle(fontSize: 12.5, color: NibrasColors.charcoal)),
            ]),
          ),
          Text(sura.title,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                  fontFamily: 'AmiriQuran', fontSize: 22, color: NibrasColors.emerald)),
        ]),
      ),
    );
  }
}

/// عنوان السورة: الاسم ونوعها وعدد آياتها، ثم البسملة إن وُجدت
class SuraHeader extends StatelessWidget {
  final Quran quran;
  final Sura sura;
  const SuraHeader({super.key, required this.quran, required this.sura});
  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return DepthCard(
      gradient: emeraldGradient,
      borderColor: NibrasColors.gold,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      child: Column(children: [
        Text(sura.title,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
                fontFamily: 'AmiriQuran', fontSize: 30, color: NibrasColors.goldLight)),
        Text('${s.t(sura.meccan ? 'qMeccan' : 'qMedinan')} · ${s.t('qAyahs', n: sura.ayas)}',
            style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 13)),
        if (quran.hasBasmalaHeader(sura.index)) ...[
          const SizedBox(height: 8),
          Text(quran.basmala,
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 24, color: Colors.white)),
        ],
      ]),
    );
  }
}

/// بطاقة نص آيات متصلة
class AyatCard extends StatelessWidget {
  final TextSpan span;
  final double fontSize;
  final Key? textKey;
  const AyatCard({super.key, required this.span, required this.fontSize, this.textKey});
  @override
  Widget build(BuildContext context) => DepthCard(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Text.rich(
            span,
            key: textKey,
            textAlign: TextAlign.justify,
            style: TextStyle(
                fontFamily: 'AmiriQuran',
                fontSize: fontSize,
                height: 2.1,
                color: NibrasColors.charcoal),
          ),
        ),
      );
}

/// أدوات مشتركة لصفحات القراءة: حجم الخط والعلامة
mixin _ReaderTools<T extends StatefulWidget> on State<T> {
  double fontSize = 26;
  (int, int)? bookmark;
  final taps = _TapCache();

  Future<void> loadTools() async {
    final p = await SharedPreferences.getInstance();
    final b = await QuranBookmark.get();
    if (!mounted) return;
    setState(() {
      fontSize = p.getDouble('quran_font_size') ?? 26;
      bookmark = b;
    });
  }

  Future<void> setFont(double v) async {
    setState(() => fontSize = v.clamp(18, 44).toDouble());
    (await SharedPreferences.getInstance()).setDouble('quran_font_size', fontSize);
  }

  TapGestureRecognizer tapFor(int sura, int aya) => taps.get(sura, aya, () async {
        final s = S.of(context);
        final messenger = ScaffoldMessenger.of(context);
        await QuranBookmark.set(sura, aya);
        if (!mounted) return;
        setState(() => bookmark = (sura, aya));
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(s.t('qBookmarkSet', n: aya)),
            backgroundColor: NibrasColors.emeraldDark,
            duration: const Duration(seconds: 2),
          ));
      });

  List<Widget> fontActions(S s) => [
        IconButton(
          tooltip: s.t('qFontSize'),
          icon: const Icon(Icons.text_decrease, color: NibrasColors.goldLight),
          onPressed: () => setFont(fontSize - 2),
        ),
        IconButton(
          tooltip: s.t('qFontSize'),
          icon: const Icon(Icons.text_increase, color: NibrasColors.goldLight),
          onPressed: () => setFont(fontSize + 2),
        ),
      ];

  void disposeTools() => taps.dispose();
}

/// قراءة سورة كاملة
class SuraScreen extends StatefulWidget {
  final int sura;

  /// إن وُجد: تنتقل الصفحة إلى هذه الآية (متابعة القراءة)
  final int? scrollToAya;
  const SuraScreen({super.key, required this.sura, this.scrollToAya});

  static String favId(int sura) => 'quran:$sura';

  @override
  State<SuraScreen> createState() => _SuraScreenState();
}

class _SuraScreenState extends State<SuraScreen> with _ReaderTools {
  late final Future<Quran> _quran = Quran.load();
  final _scroll = ScrollController();
  final _textKey = GlobalKey();
  Map<int, int> _starts = const {};
  bool _jumped = false;

  @override
  void initState() {
    super.initState();
    loadTools();
  }

  @override
  void dispose() {
    disposeTools();
    _scroll.dispose();
    super.dispose();
  }

  /// ينقل الصفحة إلى سطر الآية المطلوبة داخل النص المتصل
  void _jumpToAya() {
    final aya = widget.scrollToAya;
    if (_jumped || aya == null || aya <= 1) return;
    final box = _textKey.currentContext?.findRenderObject();
    final start = _starts[aya];
    if (box is! RenderParagraph || start == null || !_scroll.hasClients) return;
    _jumped = true;
    final rects = box.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: start + 1));
    if (rects.isEmpty) return;
    final top = box.localToGlobal(Offset(0, rects.first.top)).dy;
    final listTop = (context.findRenderObject() as RenderBox).localToGlobal(Offset.zero).dy;
    final target = _scroll.offset + top - listTop - 120;
    _scroll.jumpTo(target.clamp(0, _scroll.position.maxScrollExtent).toDouble());
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final favId = SuraScreen.favId(widget.sura);
    return FutureBuilder<Quran>(
      future: _quran,
      builder: (context, snap) {
        final quran = snap.data;
        final sura = quran?.suras[widget.sura - 1];
        Widget body;
        if (quran == null || sura == null) {
          body = const Center(child: CircularProgressIndicator(color: NibrasColors.goldLight));
        } else {
          final (span, starts) = ayatSpan(
            quran: quran,
            range: AyaRange(sura.index, 1, sura.ayas),
            bookmark: bookmark,
            onTap: tapFor,
          );
          _starts = starts;
          WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToAya());
          body = ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
            children: [
              SuraHeader(quran: quran, sura: sura),
              const SizedBox(height: 12),
              AyatCard(span: span, fontSize: fontSize, textKey: _textKey),
              const SizedBox(height: 10),
              Text(s.t('qBookmarkHint'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xAAFFFFFF), fontSize: 12)),
            ],
          );
        }
        return NibrasPage(
          title: sura?.title ?? '',
          actions: [
            ...fontActions(s),
            ListenableBuilder(
              listenable: Favorites.instance,
              builder: (context, _) {
                final fav = Favorites.instance.contains(favId);
                return IconButton(
                  tooltip: s.t(fav ? 'favRemoved' : 'favAdded'),
                  icon: Icon(fav ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: NibrasColors.goldLight),
                  onPressed: () => Favorites.instance.toggle(favId),
                );
              },
            ),
          ],
          child: body,
        );
      },
    );
  }
}

/// قراءة جزء من الأجزاء الثلاثين (لقسم ختمات القرآن)
class JuzScreen extends StatefulWidget {
  final int juz;

  /// يُستدعى عند الضغط على «أتممت قراءة هذا الجزء»
  final VoidCallback? onDone;
  const JuzScreen({super.key, required this.juz, this.onDone});
  @override
  State<JuzScreen> createState() => _JuzScreenState();
}

class _JuzScreenState extends State<JuzScreen> with _ReaderTools {
  late final Future<Quran> _quran = Quran.load();

  @override
  void initState() {
    super.initState();
    loadTools();
  }

  @override
  void dispose() {
    disposeTools();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return NibrasPage(
      title: s.t('kJuz', n: widget.juz),
      actions: fontActions(s),
      child: FutureBuilder<Quran>(
        future: _quran,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: NibrasColors.goldLight));
          }
          final quran = snap.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
            children: [
              for (final r in quran.juzRanges(widget.juz)) ...[
                if (r.from == 1)
                  SuraHeader(quran: quran, sura: quran.suras[r.sura - 1])
                else
                  Text(quran.suras[r.sura - 1].title,
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                          fontFamily: 'AmiriQuran', fontSize: 22, color: NibrasColors.goldLight)),
                const SizedBox(height: 10),
                AyatCard(
                  span: ayatSpan(quran: quran, range: r, bookmark: bookmark, onTap: tapFor).$1,
                  fontSize: fontSize,
                ),
                const SizedBox(height: 16),
              ],
              if (widget.onDone != null)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: NibrasColors.gold,
                    foregroundColor: NibrasColors.emeraldDark,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.check_circle),
                  label: Text(s.t('kDone'),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  onPressed: () {
                    widget.onDone!();
                    Navigator.of(context).maybePop();
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}
