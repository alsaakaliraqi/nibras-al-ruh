import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../data/hijri_calendar.dart';
import '../data/hijri_offset.dart';
import 'hijri_offset_screen.dart';
import '../l10n/strings.dart';
import '../services/favorites.dart';
import '../services/adhan_player.dart';
import '../services/prayer_notifications.dart';
import 'notifications_screen.dart';
import 'prayer_view.dart';
import 'sections.dart';
import 'taqibat_screen.dart';
import 'settings_screen.dart';
import 'theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  Position? _pos;
  String? _locErrorKey;
  HijriCalendar? _cal;
  Timer? _ticker;
  DateTime _now = DateTime.now();
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _loadCal();
    HijriOffset.instance.addListener(_loadCal);
    Favorites.instance.load();
    PrayerNotifications.instance.openTaqib.addListener(_openTaqib);
    WidgetsBinding.instance.addPostFrameCallback((_) => _openTaqib());
    WidgetsBinding.instance.addObserver(this);
    AdhanPlayer.instance.playing.addListener(_onAdhan);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onAdhan());
    AdhanPlayer.instance.armForeground();
    _locate();
    _ticker = Timer.periodic(const Duration(seconds: 1),
        (_) => setState(() => _now = DateTime.now()));
  }

  @override
  void dispose() {
    _ticker?.cancel();
    HijriOffset.instance.removeListener(_loadCal);
    PrayerNotifications.instance.openTaqib.removeListener(_openTaqib);
    AdhanPlayer.instance.playing.removeListener(_onAdhan);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _loadCal() => HijriCalendar.load().then((c) {
        if (mounted) setState(() => _cal = c);
      });

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) AdhanPlayer.instance.armForeground();
    if (state == AppLifecycleState.paused) AdhanPlayer.instance.disarm();
  }

  bool _adhanDialog = false;

  /// نافذة الأذان الكامل مع زر الإيقاف؛ تنغلق لحالها إذا خلص الأذان
  void _onAdhan() {
    final pr = AdhanPlayer.instance.playing.value;
    if (!mounted) return;
    if (pr == null) {
      if (_adhanDialog) Navigator.of(context, rootNavigator: true).pop();
      return;
    }
    if (_adhanDialog) return;
    _adhanDialog = true;
    final s = S.of(context);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('notifTitle', n: s.t(pr)), textAlign: TextAlign.center),
        content: const Icon(Icons.mosque_rounded, size: 56, color: NibrasColors.gold),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton.icon(
            onPressed: () => AdhanPlayer.instance.stop(),
            icon: const Icon(Icons.stop_rounded),
            label: Text(s.t('adhanStop')),
          ),
        ],
      ),
    ).then((_) => _adhanDialog = false);
  }

  void _openTaqib() {
    final id = PrayerNotifications.instance.openTaqib.value;
    if (id == null || !mounted) return;
    PrayerNotifications.instance.openTaqib.value = null;
    Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => TaqibatScreen(initial: id)));
  }

  Future<void> _locate() async {
    setState(() => _locErrorKey = null);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(() => _locErrorKey = 'locOff');
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        setState(() => _locErrorKey = 'locDenied');
        return;
      }
      final p = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.low));
      setState(() => _pos = p);
      await PrayerNotifications.instance.saveLocation(p.latitude, p.longitude);
      if (mounted) await PrayerNotifications.instance.reschedule(S.of(context).lang);
    } catch (_) {
      setState(() => _locErrorKey = 'locFailed');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final pos = _pos == null ? null : (lat: _pos!.latitude, lng: _pos!.longitude);
    final Widget body = switch (_tab) {
      1 => SectionsScreen(pos: pos),
      2 => FavoritesScreen(pos: pos),
      3 => const SettingsScreen(),
      _ => _home(s),
    };
    return Scaffold(
      body: NibrasBackground(child: SafeArea(bottom: false, child: body)),
      bottomNavigationBar: _BottomBar(
        index: _tab,
        labels: [
          s.t('tabHome'),
          s.t('tabSections'),
          s.t('tabFavorites'),
          s.t('tabSettings'),
        ],
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }

  Widget _home(S s) {
    return RefreshIndicator(
      onRefresh: _locate,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _Header(
              sub: s.t('appSub'),
              onBell: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NotificationsScreen()))),
          const SizedBox(height: 14),
          _calendarCard(s),
          const SizedBox(height: 12),
          _occasionBanner(s),
          const SizedBox(height: 14),
          if (_pos == null)
            _locationState(s)
          else
            PrayerSection(now: _now, lat: _pos!.latitude, lng: _pos!.longitude),
        ],
      ),
    );
  }

  // ───────── التقويم ─────────
  Widget _calendarCard(S s) {
    final h = _cal?.toHijri(_now);
    // الضغط على التاريخ يفتح تعديل التاريخ الهجري، وهناك زر «مطابق»
    return GestureDetector(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const HijriOffsetScreen())),
      child: DepthCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
      child: Column(children: [
        Text(s.weekday(_now.weekday),
            style: const TextStyle(
                fontSize: 17, fontWeight: FontWeight.w600, color: NibrasColors.charcoal)),
        const SizedBox(height: 4),
        Text(
          h == null ? '—' : '${h.day} ${s.hMonth(h.month)} ${h.year} ${s.t('ah')}',
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 27, fontWeight: FontWeight.w900, color: NibrasColors.emerald),
        ),
        if (h != null &&
            !h.confirmed &&
            !HijriOffset.instance.settled(h.year, h.month, todayYear: h.year, todayMonth: h.month)) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            decoration: BoxDecoration(
                color: NibrasColors.emerald, borderRadius: BorderRadius.circular(20)),
            child: Text(s.t('expected'),
                style: const TextStyle(
                    color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ],
        const Divider(height: 22, color: Color(0x33C9A227)),
        Text('${_now.day} ${s.gMonth(_now.month)} ${_now.year}',
            style: const TextStyle(
                fontSize: 17, fontWeight: FontWeight.w600, color: NibrasColors.charcoal)),
      ]),
      ),
    );
  }

  Widget _occasionBanner(S s) {
    final up = _cal?.nextOccasion(_now);
    if (up == null) return const SizedBox.shrink();
    return DepthCard(
      gradient: emeraldGradient,
      borderColor: NibrasColors.gold,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(children: [
        const Icon(Icons.auto_awesome, color: NibrasColors.goldLight),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${s.inDays(up.daysAway)} · ${s.t(up.event.type)}',
                style: const TextStyle(
                    color: NibrasColors.goldLight, fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            // نص المناسبة بلغة التطبيق
            Directionality(
              textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
              child: Text(up.event.textFor(s.lang),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      ]),
    );
  }

  // ───────── الموقع ─────────
  Widget _locationState(S s) => DepthCard(
        child: Column(children: [
          if (_locErrorKey == null) ...[
            const CircularProgressIndicator(color: NibrasColors.emerald),
            const SizedBox(height: 10),
            Text(s.t('locating')),
          ] else ...[
            Text(s.t(_locErrorKey!), textAlign: TextAlign.center),
            const SizedBox(height: 10),
            FilledButton(onPressed: _locate, child: Text(s.t('retry'))),
          ],
        ]),
      );

}

// ───────── الترويسة ─────────
class _Header extends StatelessWidget {
  final String sub;
  final VoidCallback onBell;
  const _Header({required this.sub, required this.onBell});
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      const SizedBox(width: 40),
      Expanded(
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: NibrasColors.gold.withValues(alpha: 0.6), blurRadius: 18)
              ],
            ),
            child: const Icon(Icons.mosque, color: NibrasColors.goldLight, size: 30),
          ),
          ShaderMask(
            shaderCallback: (r) => goldGradient.createShader(r),
            child: const Text('نبراس المسلم',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                    fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white)),
          ),
          Text(sub,
              style: const TextStyle(
                  color: Color(0xCCFFFFFF), fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
      ),
      IconButton(
        onPressed: onBell,
        icon: const Icon(Icons.notifications_none, color: NibrasColors.goldLight),
      ),
    ]);
  }
}

// ───────── الشريط السفلي ─────────
class _BottomBar extends StatelessWidget {
  final int index;
  final List<String> labels;
  final ValueChanged<int> onTap;
  const _BottomBar({required this.index, required this.labels, required this.onTap});

  static const _icons = [
    Icons.home_rounded,
    Icons.grid_view_rounded,
    Icons.star_rounded,
    Icons.settings,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 6, top: 6),
      decoration: BoxDecoration(
        gradient: emeraldGradient,
        border: const Border(top: BorderSide(color: NibrasColors.gold, width: 1)),
        boxShadow: depthShadow(strength: 1.2),
      ),
      child: Row(children: [
        for (var i = 0; i < _icons.length; i++)
          Expanded(
            child: InkWell(
              onTap: () => onTap(i),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: i == index
                      ? BoxDecoration(
                          gradient: goldGradient,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: depthShadow(tint: NibrasColors.gold, strength: 0.9),
                        )
                      : null,
                  child: Icon(_icons[i],
                      color: i == index ? NibrasColors.emeraldDark : Colors.white70),
                ),
                const SizedBox(height: 2),
                Text(labels[i],
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: i == index ? NibrasColors.goldLight : Colors.white70)),
              ]),
            ),
          ),
      ]),
    );
  }
}
