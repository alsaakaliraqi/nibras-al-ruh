import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../data/hijri_calendar.dart';
import '../engine/sistani_times.dart';
import '../l10n/strings.dart';
import '../services/prayer_notifications.dart';
import 'compass.dart';
import 'notifications_screen.dart';
import 'settings_screen.dart';
import 'theme.dart';

String fmtTime(DateTime? t, S s) {
  if (t == null) return '--:--';
  final l = t.toLocal().add(const Duration(seconds: 30)); // تقريب لأقرب دقيقة
  final m = l.minute.toString().padLeft(2, '0');
  if (s.lang == 'de' || s.lang == 'tr') {
    return '${l.hour.toString().padLeft(2, '0')}:$m';
  }
  final h12 = l.hour % 12 == 0 ? 12 : l.hour % 12;
  final suffix = switch (s.lang) {
    'ar' => l.hour < 12 ? 'ص' : 'م',
    'fa' => l.hour < 12 ? 'ق.ظ' : 'ب.ظ',
    'ckb' => l.hour < 12 ? 'پ.ن' : 'د.ن',
    _ => l.hour < 12 ? 'AM' : 'PM',
  };
  return '$h12:$m $suffix';
}

String fmtCountdown(Duration d) {
  if (d.isNegative) d = Duration.zero;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Position? _pos;
  String? _locErrorKey;
  HijriCalendar? _cal;
  Timer? _ticker;
  DateTime _now = DateTime.now();
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    HijriCalendar.load().then((c) => setState(() => _cal = c));
    _locate();
    _ticker = Timer.periodic(const Duration(seconds: 1),
        (_) => setState(() => _now = DateTime.now()));
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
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
    Widget body;
    switch (_tab) {
      case 0:
        body = _home(s);
      case 2:
        body = _qiblaTab(s);
      case 4:
        body = const SettingsScreen();
      default:
        body = Center(
            child: Text(s.t('soon'),
                style: const TextStyle(color: NibrasColors.goldLight, fontSize: 22)));
    }
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [NibrasColors.emerald, NibrasColors.emeraldDark],
          ),
        ),
        child: CustomPaint(
          painter: const GeometricPatternPainter(),
          child: SafeArea(bottom: false, child: body),
        ),
      ),
      bottomNavigationBar: _BottomBar(
        index: _tab,
        labels: [
          s.t('tabHome'),
          s.t('tabCalendar'),
          s.t('qibla'),
          s.t('tabDuas'),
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
          if (_pos == null) _locationState(s) else ..._prayerSection(s),
        ],
      ),
    );
  }

  // ───────── التقويم ─────────
  Widget _calendarCard(S s) {
    final h = _cal?.toHijri(_now);
    return DepthCard(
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
        if (h != null && !h.confirmed) ...[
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

  // ───────── المواقيت والقبلة ─────────
  List<Widget> _prayerSection(S s) {
    final lat = _pos!.latitude, lng = _pos!.longitude;
    const engine = SistaniEngine();
    final t = engine.compute(_now, lat, lng);
    final tomorrow = engine.compute(_now.add(const Duration(days: 1)), lat, lng);

    // الصلاة القادمة: الفجر، الظهر، المغرب، وإلا فجر الغد
    final candidates = <(String, DateTime?)>[
      ('fajr', t.fajr),
      ('dhuhr', t.dhuhr),
      ('maghrib', t.maghrib),
      ('fajr', tomorrow.fajr),
    ];
    final next = candidates.firstWhere((c) => c.$2 != null && c.$2!.isAfter(_now),
        orElse: () => ('dhuhr', tomorrow.dhuhr));

    final rows = <(String, DateTime?, IconData)>[
      ('fajr', t.fajr, Icons.wb_twilight),
      ('sunrise', t.sunrise, Icons.wb_sunny_outlined),
      ('dhuhr', t.dhuhr, Icons.wb_sunny),
      ('sunset', t.sunset, Icons.wb_twilight),
      ('maghrib', t.maghrib, Icons.nights_stay_outlined),
      ('midnight', t.midnight, Icons.dark_mode_outlined),
    ];

    final qibla = SistaniEngine.qibla(lat, lng);
    final km = SistaniEngine.distanceToKaaba(lat, lng);

    return [
      DepthCard(
        gradient: goldGradient,
        borderColor: const Color(0xFFFFF1B8),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.t('nextPrayer'),
                  style: const TextStyle(
                      color: NibrasColors.emeraldDark,
                      fontSize: 14,
                      fontWeight: FontWeight.w700)),
              Text(s.t(next.$1),
                  style: const TextStyle(
                      color: NibrasColors.emeraldDark,
                      fontSize: 30,
                      fontWeight: FontWeight.w900)),
              Text(fmtTime(next.$2, s),
                  style: const TextStyle(
                      color: NibrasColors.emeraldDark,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: NibrasColors.emerald,
              borderRadius: BorderRadius.circular(24),
              boxShadow: depthShadow(strength: 0.6),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.timer_outlined, color: NibrasColors.goldLight, size: 18),
              const SizedBox(width: 6),
              Text(fmtCountdown(next.$2!.difference(_now)),
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()])),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      DepthCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(children: [
          for (var i = 0; i < rows.length; i++) ...[
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              decoration: rows[i].$1 == next.$1 && rows[i].$2 == next.$2
                  ? BoxDecoration(
                      color: const Color(0x33C9A227),
                      borderRadius: BorderRadius.circular(12))
                  : null,
              child: Row(children: [
                Icon(rows[i].$3, color: NibrasColors.gold, size: 22),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(s.t(rows[i].$1),
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: NibrasColors.charcoal))),
                Text(fmtTime(rows[i].$2, s),
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: NibrasColors.emerald)),
              ]),
            ),
            if (i < rows.length - 1) const Divider(height: 1, color: Color(0x22000000)),
          ],
        ]),
      ),
      if (t.fajr == null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(s.t('noFajr'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: NibrasColors.goldLight)),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(s.t('source'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xAAFFFFFF), fontSize: 11)),
      ),
      GestureDetector(
        onTap: () => setState(() => _tab = 2),
        child: DepthCard(
          gradient: emeraldGradient,
          borderColor: NibrasColors.gold,
          child: Row(children: [
            LiveQiblaCompass(qibla: qibla, lat: lat, lng: lng, size: 96),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.t('qibla'),
                    style: const TextStyle(
                        color: NibrasColors.goldLight,
                        fontSize: 16,
                        fontWeight: FontWeight.w700)),
                Text('${qibla.toStringAsFixed(1)}°',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
                Text(s.t('distance', n: km.toStringAsFixed(0)),
                    style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 13)),
                Text(s.t('fromNorth'),
                    style: const TextStyle(color: Color(0x99FFFFFF), fontSize: 11)),
              ]),
            ),
          ]),
        ),
      ),
    ];
  }

  // ───────── تبويب القبلة ─────────
  Widget _qiblaTab(S s) {
    if (_pos == null) {
      return Center(
          child: Padding(padding: const EdgeInsets.all(16), child: _locationState(s)));
    }
    final lat = _pos!.latitude, lng = _pos!.longitude;
    final qibla = SistaniEngine.qibla(lat, lng);
    final km = SistaniEngine.distanceToKaaba(lat, lng);
    return LayoutBuilder(builder: (context, c) {
      final size = (c.maxWidth < c.maxHeight ? c.maxWidth : c.maxHeight) * 0.72;
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(s.t('qibla'),
                style: const TextStyle(
                    color: NibrasColors.goldLight, fontSize: 26, fontWeight: FontWeight.w900)),
            Text('${qibla.toStringAsFixed(1)}° · ${s.t('distance', n: km.toStringAsFixed(0))}',
                style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 14)),
            const SizedBox(height: 16),
            LiveQiblaCompass(
                qibla: qibla, lat: lat, lng: lng, size: size.clamp(200, 420), showGuidance: true),
          ]),
        ),
      );
    });
  }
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
    Icons.calendar_month,
    Icons.explore,
    Icons.menu_book,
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
