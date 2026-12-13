import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../engine/prayer_calc.dart';
import '../engine/sistani_times.dart';
import '../l10n/strings.dart';
import 'compass.dart';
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

/// خلفية التطبيق الخضراء مع الزخرفة
class NibrasBackground extends StatelessWidget {
  final Widget child;
  const NibrasBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [NibrasColors.emerald, NibrasColors.emeraldDark],
          ),
        ),
        child: CustomPaint(painter: const GeometricPatternPainter(), child: child),
      );
}

/// صفحة داخلية بعنوان وزر رجوع يتبع اتجاه اللغة
class NibrasPage extends StatelessWidget {
  final String title;
  final Widget child;
  final List<Widget>? actions;
  const NibrasPage({super.key, required this.title, required this.child, this.actions});
  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: Icon(s.rtl ? Icons.arrow_forward : Icons.arrow_back,
              color: NibrasColors.goldLight),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        backgroundColor: NibrasColors.emerald,
        foregroundColor: NibrasColors.goldLight,
        centerTitle: true,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: actions,
      ),
      body: NibrasBackground(child: SafeArea(top: false, child: child)),
    );
  }
}

/// بطاقة الصلاة القادمة + جدول المواقيت + بطاقة القبلة
class PrayerSection extends StatelessWidget {
  final DateTime now;
  final double lat, lng;
  const PrayerSection({super.key, required this.now, required this.lat, required this.lng});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final calc = PrayerCalc.instance;
    final t = calc.compute(now, lat, lng);
    final tomorrow = calc.compute(now.add(const Duration(days: 1)), lat, lng);

    // الصلاة القادمة حسب المذهب، وإلا فجر الغد
    final candidates = <(String, DateTime?)>[
      for (final p in calc.prayers) (p, t[p]),
      ('fajr', tomorrow.fajr),
    ];
    final next = candidates.firstWhere((c) => c.$2 != null && c.$2!.isAfter(now),
        orElse: () => ('dhuhr', tomorrow.dhuhr));

    const icons = {
      'fajr': Icons.wb_twilight,
      'sunrise': Icons.wb_sunny_outlined,
      'dhuhr': Icons.wb_sunny,
      'asr': Icons.light_mode_outlined,
      'sunset': Icons.wb_twilight,
      'maghrib': Icons.nights_stay_outlined,
      'isha': Icons.bedtime_outlined,
      'midnight': Icons.dark_mode_outlined,
    };
    final rows = <(String, DateTime?, IconData)>[
      for (final r in calc.rows) (r, t[r], icons[r]!),
    ];

    final qibla = SistaniEngine.qibla(lat, lng);
    final km = SistaniEngine.distanceToKaaba(lat, lng);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
              Text(fmtCountdown(next.$2!.difference(now)),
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
        child: Text(calc.sunni ? s.t('sourceSunni', n: s.t('m_${calc.method}')) : s.t('source'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xAAFFFFFF), fontSize: 11)),
      ),
      GestureDetector(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => QiblaPage(lat: lat, lng: lng))),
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
    ]);
  }
}

/// صفحة أوقات الصلاة (من الأقسام) — لها عدّاد خاص بها
class PrayerTimesPage extends StatefulWidget {
  final double lat, lng;
  const PrayerTimesPage({super.key, required this.lat, required this.lng});
  @override
  State<PrayerTimesPage> createState() => _PrayerTimesPageState();
}

class _PrayerTimesPageState extends State<PrayerTimesPage> {
  DateTime _now = DateTime.now();
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1),
        (_) => setState(() => _now = DateTime.now()));
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => NibrasPage(
        title: S.of(context).t('secPrayerTimes'),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [PrayerSection(now: _now, lat: widget.lat, lng: widget.lng)],
        ),
      );
}

/// صفحة اتجاه القبلة الكاملة
class QiblaPage extends StatelessWidget {
  final double lat, lng;
  const QiblaPage({super.key, required this.lat, required this.lng});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final qibla = SistaniEngine.qibla(lat, lng);
    final km = SistaniEngine.distanceToKaaba(lat, lng);
    return NibrasPage(
      title: s.t('secQibla'),
      child: LayoutBuilder(builder: (context, c) {
        final size = (c.maxWidth < c.maxHeight ? c.maxWidth : c.maxHeight) * 0.72;
        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(
                  '${qibla.toStringAsFixed(1)}° · ${s.t('distance', n: km.toStringAsFixed(0))}',
                  style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 14)),
              const SizedBox(height: 16),
              LiveQiblaCompass(
                  qibla: qibla,
                  lat: lat,
                  lng: lng,
                  size: size.clamp(200, 420),
                  showGuidance: true),
            ]),
          ),
        );
      }),
    );
  }
}
