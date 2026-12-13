import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/favorites.dart';
import 'prayer_view.dart';
import 'amal_screen.dart';
import 'calendar_screen.dart';
import 'tasbih_screen.dart';
import 'ziyarat_screen.dart';
import 'duas_screen.dart';
import 'khatma_screen.dart';
import 'quran_screen.dart';
import '../data/quran.dart';
import 'taqibat_screen.dart';
import 'theme.dart';

/// قسم من أقسام التطبيق
class Section {
  final String id;
  final String titleKey;
  final IconData icon;
  final bool needsLocation;
  const Section(this.id, this.titleKey, this.icon, {this.needsLocation = false});

  String get favId => 'section:$id';
}

/// الأقسام بالترتيب المعتمد
const sections = <Section>[
  Section('quran', 'secQuran', Icons.auto_stories),
  Section('khatmat', 'secKhatmat', Icons.checklist_rtl),
  Section('prayerTimes', 'secPrayerTimes', Icons.access_time_filled, needsLocation: true),
  Section('ziyarat', 'secZiyarat', Icons.mosque),
  Section('duas', 'secDuas', Icons.menu_book),
  Section('tasbih', 'secTasbih', Icons.radio_button_checked),
  Section('taqibat', 'secTaqibat', Icons.volunteer_activism),
  Section('qibla', 'secQibla', Icons.explore, needsLocation: true),
  Section('calendar', 'secCalendar', Icons.calendar_month),
  Section('amal', 'secAmal', Icons.nights_stay),
];

Section? sectionByFavId(String favId) {
  for (final sec in sections) {
    if (sec.favId == favId) return sec;
  }
  return null;
}

/// موقع المستخدم كما حدّدته الشاشة الرئيسية (null إذا لم يتحدد بعد)
typedef LatLng = ({double lat, double lng});

void openSection(BuildContext context, Section sec, LatLng? pos) {
  final s = S.of(context);
  final Widget page;
  if (sec.needsLocation && pos == null) {
    page = _MessagePage(title: s.t(sec.titleKey), message: s.t('notifNeedLoc'));
  } else {
    page = switch (sec.id) {
      'prayerTimes' => PrayerTimesPage(lat: pos!.lat, lng: pos.lng),
      'qibla' => QiblaPage(lat: pos!.lat, lng: pos.lng),
      'taqibat' => const TaqibatScreen(),
      'quran' => const QuranScreen(),
      'khatmat' => const KhatmaScreen(),
      'amal' => const AmalMonthsScreen(),
      'duas' => const DuasScreen(),
      'tasbih' => const TasbihScreen(),
      'ziyarat' => const ZiyaratScreen(),
      'calendar' => const CalendarScreen(),
      _ => _MessagePage(title: s.t(sec.titleKey), message: s.t('soon')),
    };
  }
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
}

Future<void> toggleFavorite(BuildContext context, String favId) async {
  final s = S.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final added = await Favorites.instance.toggle(favId);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(s.t(added ? 'favAdded' : 'favRemoved')),
      backgroundColor: NibrasColors.emeraldDark,
      duration: const Duration(seconds: 2),
    ));
}

/// شبكة بطاقات الأقسام (تُستخدم في تبويب الأقسام وتبويب المفضلة)
class SectionGrid extends StatelessWidget {
  final List<Section> items;
  final LatLng? pos;
  const SectionGrid({super.key, required this.items, required this.pos});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Favorites.instance,
      builder: (context, _) => GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 0.95,
        ),
        itemCount: items.length,
        itemBuilder: (context, i) => _SectionTile(sec: items[i], pos: pos),
      ),
    );
  }
}

class _SectionTile extends StatelessWidget {
  final Section sec;
  final LatLng? pos;
  const _SectionTile({required this.sec, required this.pos});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final fav = Favorites.instance.contains(sec.favId);
    return GestureDetector(
      onTap: () => openSection(context, sec, pos),
      child: DepthCard(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 12),
        child: Column(children: [
          Align(
            alignment: AlignmentDirectional.topEnd,
            child: IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: s.t(fav ? 'favRemoved' : 'favAdded'),
              icon: Icon(fav ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: NibrasColors.gold, size: 26),
              onPressed: () => toggleFavorite(context, sec.favId),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: emeraldGradient,
                shape: BoxShape.circle,
                border: Border.all(color: NibrasColors.gold, width: 1.5),
                boxShadow: depthShadow(tint: NibrasColors.emerald, strength: 0.8),
              ),
              child: FittedBox(
                  child: Icon(sec.icon, color: NibrasColors.goldLight)),
            ),
          ),
          const SizedBox(height: 10),
          Text(s.t(sec.titleKey),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w800, color: NibrasColors.emerald)),
        ]),
      ),
    );
  }
}

/// عنوان تبويب داخل الشاشة الرئيسية
class TabTitle extends StatelessWidget {
  final String text;
  const TabTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: ShaderMask(
          shaderCallback: (r) => goldGradient.createShader(r),
          child: Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white)),
        ),
      );
}

/// تبويب الأقسام
class SectionsScreen extends StatelessWidget {
  final LatLng? pos;
  const SectionsScreen({super.key, required this.pos});
  @override
  Widget build(BuildContext context) => Column(children: [
        TabTitle(S.of(context).t('tabSections')),
        Expanded(child: SectionGrid(items: sections, pos: pos)),
      ]);
}

/// تبويب المفضلة: ما أضافه المستخدم من الأقسام
class FavoritesScreen extends StatelessWidget {
  final LatLng? pos;
  const FavoritesScreen({super.key, required this.pos});
  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return ListenableBuilder(
      listenable: Favorites.instance,
      builder: (context, _) {
        final items = [
          for (final id in Favorites.instance.ids) ?sectionByFavId(id),
        ];
        // السور المضافة من صفحة القراءة
        final suras = [
          for (final id in Favorites.instance.ids)
            if (id.startsWith('quran:')) ?int.tryParse(id.substring(6)),
        ];
        return Column(children: [
          TabTitle(s.t('tabFavorites')),
          Expanded(
            child: items.isEmpty && suras.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: DepthCard(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.star_outline_rounded,
                              color: NibrasColors.gold, size: 56),
                          const SizedBox(height: 8),
                          Text(s.t('favEmpty'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: NibrasColors.emerald)),
                          const SizedBox(height: 6),
                          Text(s.t('favHint'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: NibrasColors.charcoal)),
                        ]),
                      ),
                    ),
                  )
                : Column(children: [
                    if (suras.isNotEmpty) _FavoriteSuras(suras: suras),
                    Expanded(child: SectionGrid(items: items, pos: pos)),
                  ]),
          ),
        ]);
      },
    );
  }
}

class _MessagePage extends StatelessWidget {
  final String title, message;
  const _MessagePage({required this.title, required this.message});
  @override
  Widget build(BuildContext context) => NibrasPage(
        title: title,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: NibrasColors.goldLight, fontSize: 20, fontWeight: FontWeight.w700)),
          ),
        ),
      );
}

/// شريط السور المفضلة: اضغط على السورة لفتحها
class _FavoriteSuras extends StatelessWidget {
  final List<int> suras;
  const _FavoriteSuras({required this.suras});
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Quran>(
      future: Quran.load(),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox(height: 8);
        return SizedBox(
          height: 64,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            children: [
              for (final n in suras)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 10),
                  child: ActionChip(
                    avatar: const Icon(Icons.auto_stories, color: NibrasColors.emerald, size: 18),
                    label: Text(snap.data!.suras[n - 1].title,
                        style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 18)),
                    backgroundColor: const Color(0xFFFFFDF7),
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => SuraScreen(sura: n))),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
