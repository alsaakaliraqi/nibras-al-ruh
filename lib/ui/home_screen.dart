import 'dart:async';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../data/hijri_calendar.dart';
import '../engine/sistani_times.dart';
import 'theme.dart';

const _weekdays = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
const _gMonths = [
  'كانون الثاني', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران',
  'تموز', 'آب', 'أيلول', 'تشرين الأول', 'تشرين الثاني', 'كانون الأول'
];
const _typeLabel = {
  'wiladah': 'ولادة',
  'shahadah': 'شهادة',
  'wafat': 'وفاة',
  'eid': 'عيد',
};

String fmtTime(DateTime? t) {
  if (t == null) return '--:--';
  final l = t.toLocal().add(const Duration(seconds: 30));
  final h12 = l.hour % 12 == 0 ? 12 : l.hour % 12;
  final m = l.minute.toString().padLeft(2, '0');
  return '$h12:$m ${l.hour < 12 ? 'ص' : 'م'}';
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
  String? _locError;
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
    setState(() => _locError = null);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(() => _locError = 'خدمة الموقع مطفية. شغّلها من إعدادات الجهاز.');
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        setState(() => _locError = 'نحتاج إذن الموقع حتى نحسب المواقيت والقبلة.');
        return;
      }
      final p = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.low));
      setState(() => _pos = p);
    } catch (e) {
      setState(() => _locError = 'تعذّر تحديد الموقع.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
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
            child: SafeArea(
              bottom: false,
              child: _tab == 0 ? _home() : _comingSoon(),
            ),
          ),
        ),
        bottomNavigationBar: _BottomBar(
          index: _tab,
          onTap: (i) => setState(() => _tab = i),
        ),
      ),
    );
  }

  Widget _comingSoon() => const Center(
        child: Text('قريباً',
            style: TextStyle(color: NibrasColors.goldLight, fontSize: 22)),
      );

  Widget _home() {
    return RefreshIndicator(
      onRefresh: _locate,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const _Header(),
          const SizedBox(height: 14),
          _calendarCard(),
          const SizedBox(height: 12),
          _occasionBanner(),
          const SizedBox(height: 14),
          if (_pos == null) _locationState() else ..._prayerSection(),
        ],
      ),
    );
  }

  // ───────── التقويم ─────────
  Widget _calendarCard() {
    final h = _cal?.toHijri(_now);
    return DepthCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
      child: Column(children: [
        Text(_weekdays[_now.weekday - 1],
            style: const TextStyle(fontSize: 16, color: NibrasColors.charcoal)),
        const SizedBox(height: 4),
        Text(
          h == null ? '—' : '${h.day} ${h.monthName} ${h.year} هـ',
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 26, fontWeight: FontWeight.w800, color: NibrasColors.emerald),
        ),
        if (h != null && !h.confirmed) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            decoration: BoxDecoration(
                color: NibrasColors.emerald, borderRadius: BorderRadius.circular(20)),
            child: const Text('متوقع',
                style: TextStyle(color: Colors.white, fontSize: 12)),
          ),
        ],
        const Divider(height: 22, color: Color(0x33C9A227)),
        Text('${_now.day} ${_gMonths[_now.month - 1]} ${_now.year} م',
            style: const TextStyle(fontSize: 16, color: NibrasColors.charcoal)),
      ]),
    );
  }

  Widget _occasionBanner() {
    final up = _cal?.nextOccasion(_now);
    if (up == null) return const SizedBox.shrink();
    final when = up.daysAway == 0
        ? 'اليوم'
        : up.daysAway == 1
            ? 'غداً'
            : 'بعد ${up.daysAway} أيام';
    return DepthCard(
      gradient: emeraldGradient,
      borderColor: NibrasColors.gold,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(children: [
        const Icon(Icons.auto_awesome, color: NibrasColors.goldLight),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$when · ${_typeLabel[up.event.type] ?? ''}',
                style: const TextStyle(color: NibrasColors.goldLight, fontSize: 13)),
            const SizedBox(height: 2),
            Text(up.event.text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 15)),
          ]),
        ),
      ]),
    );
  }

  // ───────── الموقع ─────────
  Widget _locationState() => DepthCard(
        child: Column(children: [
          if (_locError == null) ...[
            const CircularProgressIndicator(color: NibrasColors.emerald),
            const SizedBox(height: 10),
            const Text('جاري تحديد موقعك…'),
          ] else ...[
            Text(_locError!, textAlign: TextAlign.center),
            const SizedBox(height: 10),
            FilledButton(onPressed: _locate, child: const Text('إعادة المحاولة')),
          ],
        ]),
      );

  // ───────── المواقيت والقبلة ─────────
  List<Widget> _prayerSection() {
    final lat = _pos!.latitude, lng = _pos!.longitude;
    const engine = SistaniEngine();
    final t = engine.compute(_now, lat, lng);
    final tomorrow = engine.compute(_now.add(const Duration(days: 1)), lat, lng);

    // الصلاة القادمة: الفجر، الظهر، المغرب، وإلا فجر الغد
    final candidates = <(String, DateTime?)>[
      ('الفجر', t.fajr),
      ('الظهر', t.dhuhr),
      ('المغرب', t.maghrib),
      ('الفجر', tomorrow.fajr),
    ];
    final next = candidates.firstWhere(
        (c) => c.$2 != null && c.$2!.isAfter(_now),
        orElse: () => ('الظهر', tomorrow.dhuhr));

    final rows = <(String, DateTime?, IconData)>[
      ('الفجر', t.fajr, Icons.wb_twilight),
      ('الشروق', t.sunrise, Icons.wb_sunny_outlined),
      ('الظهر', t.dhuhr, Icons.wb_sunny),
      ('الغروب', t.sunset, Icons.wb_twilight),
      ('المغرب', t.maghrib, Icons.nights_stay_outlined),
      ('منتصف الليل الشرعي', t.midnight, Icons.dark_mode_outlined),
    ];

    final qibla = SistaniEngine.qibla(lat, lng);
    final km = SistaniEngine.distanceToKaaba(lat, lng);

    return [
      // بطاقة الصلاة القادمة
      DepthCard(
        gradient: goldGradient,
        borderColor: const Color(0xFFFFF1B8),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('الصلاة القادمة',
                  style: TextStyle(color: NibrasColors.emeraldDark, fontSize: 14)),
              Text(next.$1,
                  style: const TextStyle(
                      color: NibrasColors.emeraldDark,
                      fontSize: 30,
                      fontWeight: FontWeight.w900)),
              Text(fmtTime(next.$2),
                  style: const TextStyle(
                      color: NibrasColors.emeraldDark,
                      fontSize: 18,
                      fontWeight: FontWeight.w600)),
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
                      fontFeatures: [FontFeature.tabularFigures()])),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 12),

      // جدول المواقيت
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
                    child: Text(rows[i].$1,
                        style: const TextStyle(
                            fontSize: 16, color: NibrasColors.charcoal))),
                Text(fmtTime(rows[i].$2),
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: NibrasColors.emerald)),
              ]),
            ),
            if (i < rows.length - 1)
              const Divider(height: 1, color: Color(0x22000000)),
          ],
        ]),
      ),
      if (t.fajr == null)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text('لا يتحقق الفجر الصادق في هذه الليلة بحسب أفق مدينتك.',
              textAlign: TextAlign.center,
              style: TextStyle(color: NibrasColors.goldLight)),
        ),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'وفق مركز البحوث الفلكية – مكتب سماحة السيد السيستاني (دام ظله)\nيستحسن الاحتياط بعض الدقائق لصلاة الصبح',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xAAFFFFFF), fontSize: 11),
        ),
      ),

      // بطاقة القبلة
      DepthCard(
        gradient: emeraldGradient,
        borderColor: NibrasColors.gold,
        child: Row(children: [
          _CompassDial(degrees: qibla, size: 96),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('القبلة',
                  style: TextStyle(color: NibrasColors.goldLight, fontSize: 16)),
              Text('${qibla.toStringAsFixed(1)}°',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
              Text('على بعد ${km.toStringAsFixed(0)} كم',
                  style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 13)),
              const Text('من الشمال الجغرافي',
                  style: TextStyle(color: Color(0x99FFFFFF), fontSize: 11)),
            ]),
          ),
        ]),
      ),
    ];
  }
}

// ───────── الترويسة ─────────
class _Header extends StatelessWidget {
  const _Header();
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
                BoxShadow(
                    color: NibrasColors.gold.withValues(alpha: 0.6), blurRadius: 18)
              ],
            ),
            child: const Icon(Icons.mosque, color: NibrasColors.goldLight, size: 30),
          ),
          ShaderMask(
            shaderCallback: (r) => goldGradient.createShader(r),
            child: const Text('نبراس الروح',
                style: TextStyle(
                    fontSize: 30, fontWeight: FontWeight.w900, color: Colors.white)),
          ),
          const Text('Nibras Al-Ruh',
              style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 12)),
        ]),
      ),
      IconButton(
        onPressed: () {},
        icon: const Icon(Icons.notifications_none, color: NibrasColors.goldLight),
      ),
    ]);
  }
}

// ───────── قرص البوصلة (ثابت بالنسبة للشمال - البوصلة الحية لاحقاً) ─────────
class _CompassDial extends StatelessWidget {
  final double degrees;
  final double size;
  const _CompassDial({required this.degrees, required this.size});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: goldGradient,
        boxShadow: depthShadow(),
      ),
      padding: const EdgeInsets.all(5),
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
              colors: [NibrasColors.emeraldLight, NibrasColors.emeraldDark]),
        ),
        child: CustomPaint(painter: _NeedlePainter(degrees)),
      ),
    );
  }
}

class _NeedlePainter extends CustomPainter {
  final double degrees;
  _NeedlePainter(this.degrees);
  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    final r = s.width / 2;
    final tp = TextPainter(
        text: const TextSpan(
            text: 'N',
            style: TextStyle(color: NibrasColors.goldLight, fontSize: 11)),
        textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(canvas, Offset(c.dx - tp.width / 2, 3));
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(degrees * math.pi / 180);
    final needle = Path()
      ..moveTo(0, -r * 0.78)
      ..lineTo(r * 0.12, 0)
      ..lineTo(0, r * 0.18)
      ..lineTo(-r * 0.12, 0)
      ..close();
    canvas.drawPath(needle, Paint()..shader = goldGradient.createShader(Rect.fromCircle(center: Offset.zero, radius: r)));
    canvas.drawRect(Rect.fromCenter(center: Offset(0, -r * 0.82), width: 10, height: 10),
        Paint()..color = Colors.black);
    canvas.restore();
    canvas.drawCircle(c, 4, Paint()..color = NibrasColors.goldLight);
  }

  @override
  bool shouldRepaint(_NeedlePainter old) => old.degrees != degrees;
}

// ───────── الشريط السفلي ─────────
class _BottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _BottomBar({required this.index, required this.onTap});

  static const _items = [
    (Icons.home_rounded, 'الرئيسية'),
    (Icons.calendar_month, 'التقويم'),
    (Icons.explore, 'القبلة'),
    (Icons.menu_book, 'الأدعية والزيارات'),
    (Icons.settings, 'الإعدادات'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).padding.bottom + 6, top: 6),
      decoration: BoxDecoration(
        gradient: emeraldGradient,
        border: const Border(top: BorderSide(color: NibrasColors.gold, width: 1)),
        boxShadow: depthShadow(strength: 1.2),
      ),
      child: Row(children: [
        for (var i = 0; i < _items.length; i++)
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
                  child: Icon(_items[i].$1,
                      color: i == index ? NibrasColors.emeraldDark : Colors.white70),
                ),
                const SizedBox(height: 2),
                Text(_items[i].$2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 10.5,
                        color: i == index ? NibrasColors.goldLight : Colors.white70)),
              ]),
            ),
          ),
      ]),
    );
  }
}
