import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import 'theme.dart';

class HeadingReading {
  final double heading; // درجات من الشمال (جغرافي إذا isTrue)
  final double? accuracy;
  final bool isTrue;
  HeadingReading(this.heading, this.accuracy, this.isTrue);
}

/// مصدر اتجاه الجهاز:
/// iOS: كود Swift خاص (AppDelegate) يعطي الشمال الجغرافي مباشرة ويتعامل مع تدوير الشاشة.
/// أندرويد: مكتبة flutter_compass (شمال مغناطيسي) + الانحراف من نموذج أندرويد المدمج.
class HeadingSource {
  static const _geomag = MethodChannel('nibras/geomag');
  static const _iosHeading = EventChannel('nibras/heading');
  static Stream<HeadingReading>? _iosShared;

  static Future<double> declination(double lat, double lng) async {
    if (defaultTargetPlatform != TargetPlatform.android) return 0;
    try {
      final v = await _geomag
          .invokeMethod<double>('declination', {'lat': lat, 'lng': lng, 'alt': 0.0});
      return v ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// null = الجهاز ما بيه حساس بوصلة
  static Stream<HeadingReading>? stream() {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      // مصدر واحد مشترك لكل البوصلات بالتطبيق (القناة الأصلية تدعم مستمع واحد)
      return _iosShared ??= _iosHeading.receiveBroadcastStream().map((e) {
        final l = (e as List).cast<num>();
        return HeadingReading(l[0].toDouble(), l[1].toDouble(), l[2] > 0);
      }).asBroadcastStream();
    }
    final events = FlutterCompass.events;
    if (events == null) return null;
    return events
        .where((e) => e.heading != null)
        .map((e) => HeadingReading(e.heading!, e.accuracy, false));
  }
}

/// بوصلة القبلة الحية: القرص يدور مع الجهاز، والإبرة تشير دائماً إلى الكعبة
class LiveQiblaCompass extends StatefulWidget {
  final double qibla; // درجة القبلة من الشمال الجغرافي
  final double lat, lng;
  final double size;
  final bool showGuidance;

  const LiveQiblaCompass({
    super.key,
    required this.qibla,
    required this.lat,
    required this.lng,
    this.size = 96,
    this.showGuidance = false,
  });

  @override
  State<LiveQiblaCompass> createState() => _LiveQiblaCompassState();
}

class _LiveQiblaCompassState extends State<LiveQiblaCompass> {
  StreamSubscription<HeadingReading>? _sub;
  double? _heading; // من الشمال الجغرافي
  double? _accuracy;
  double _decl = 0;
  double _turns = 0; // دوران تراكمي حتى ما يلف القرص دورة كاملة عند المرور بـ 0/360
  bool _noSensor = false;
  Timer? _noReadingTimer;

  @override
  void initState() {
    super.initState();
    HeadingSource.declination(widget.lat, widget.lng)
        .then((d) => mounted ? setState(() => _decl = d) : null);
    final s = HeadingSource.stream();
    if (s == null) {
      _noSensor = true;
      return;
    }
    // بعض الأجهزة (مثل iPad Pro الحديثة) تعلن دعم الاتجاه لكن ما بيها حساس مغناطيسي فعلي،
    // فإذا ما وصلت أي قراءة خلال 4 ثواني نعتبر الجهاز بدون بوصلة
    _noReadingTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _heading == null) setState(() => _noSensor = true);
    });
    _sub = s.listen((e) {
      _noReadingTimer?.cancel();
      final h = (e.heading + (e.isTrue ? 0 : _decl) + 360) % 360;
      setState(() {
        if (_heading == null) {
          _turns = -h / 360;
        } else {
          final delta = ((h - _heading! + 540) % 360) - 180;
          _turns -= delta / 360;
        }
        _heading = h;
        _accuracy = e.accuracy;
      });
    }, onError: (_) {
      if (mounted) setState(() => _noSensor = true);
    });
  }

  @override
  void dispose() {
    _noReadingTimer?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final heading = _heading ?? 0;
    // فرق الزاوية بين اتجاه الجهاز والقبلة (-180..180)
    final diff = ((widget.qibla - heading + 540) % 360) - 180;
    final aligned = _heading != null && diff.abs() <= 3;

    final dial = AnimatedRotation(
      turns: _turns,
      duration: const Duration(milliseconds: 250),
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: CompassDial(qibla: widget.qibla, glow: aligned),
      ),
    );

    if (!widget.showGuidance) return dial;

    String guidance;
    if (_noSensor) {
      guidance = s.t('noCompass');
    } else if (_heading == null) {
      guidance = '…';
    } else if (aligned) {
      guidance = s.t('facing');
    } else if (diff > 0) {
      guidance = s.t('turnRight', n: diff.round());
    } else {
      guidance = s.t('turnLeft', n: (-diff).round());
    }

    return Column(mainAxisSize: MainAxisSize.min, children: [
      // مؤشر ثابت أعلى القرص = اتجاه أعلى الشاشة
      const Icon(Icons.arrow_drop_down, color: NibrasColors.goldLight, size: 36),
      dial,
      const SizedBox(height: 18),
      Text(guidance,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: aligned ? NibrasColors.goldLight : Colors.white)),
      if (_heading != null) ...[
        const SizedBox(height: 6),
        Text('${heading.toStringAsFixed(0)}° → ${widget.qibla.toStringAsFixed(0)}°',
            textDirection: TextDirection.ltr,
            style: const TextStyle(color: Color(0x99FFFFFF), fontSize: 12)),
      ],
      if (_accuracy != null && _accuracy! > 15) ...[
        const SizedBox(height: 10),
        Text(s.t('calibrate'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 13)),
      ],
    ]);
  }
}

/// قرص البوصلة: الشمال لأعلى القرص، والإبرة الذهبية على درجة القبلة
class CompassDial extends StatelessWidget {
  final double qibla;
  final bool glow;
  const CompassDial({super.key, required this.qibla, this.glow = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: goldGradient,
        boxShadow: [
          ...depthShadow(),
          if (glow)
            BoxShadow(
                color: NibrasColors.goldLight.withValues(alpha: 0.9),
                blurRadius: 30,
                spreadRadius: 2),
        ],
      ),
      padding: const EdgeInsets.all(5),
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient:
              RadialGradient(colors: [NibrasColors.emeraldLight, NibrasColors.emeraldDark]),
        ),
        child: CustomPaint(painter: _DialPainter(qibla)),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  final double qibla;
  _DialPainter(this.qibla);

  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    final r = s.width / 2;
    final tick = Paint()
      ..color = NibrasColors.goldLight.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    for (var i = 0; i < 72; i++) {
      final a = i * 5 * math.pi / 180;
      final long = i % 18 == 0;
      final o = Offset(c.dx + math.sin(a) * (r - 3), c.dy - math.cos(a) * (r - 3));
      final inner = Offset(c.dx + math.sin(a) * (r - (long ? 11 : 6)),
          c.dy - math.cos(a) * (r - (long ? 11 : 6)));
      canvas.drawLine(inner, o, tick);
    }
    final fs = r * 0.16;
    for (final (label, deg) in [('N', 0.0), ('E', 90.0), ('S', 180.0), ('W', 270.0)]) {
      final a = deg * math.pi / 180;
      final tp = TextPainter(
          text: TextSpan(
              text: label,
              style: TextStyle(
                  color: label == 'N' ? NibrasColors.goldLight : Colors.white70,
                  fontSize: fs,
                  fontWeight: FontWeight.w800)),
          textDirection: TextDirection.ltr)
        ..layout();
      final p = Offset(c.dx + math.sin(a) * (r * 0.68), c.dy - math.cos(a) * (r * 0.68));
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    }
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(qibla * math.pi / 180);
    final needle = Path()
      ..moveTo(0, -r * 0.80)
      ..lineTo(r * 0.10, 0)
      ..lineTo(0, r * 0.16)
      ..lineTo(-r * 0.10, 0)
      ..close();
    canvas.drawShadow(needle, Colors.black, 3, false);
    canvas.drawPath(
        needle,
        Paint()
          ..shader =
              goldGradient.createShader(Rect.fromCircle(center: Offset.zero, radius: r)));
    final k = r * 0.13;
    canvas.drawRect(Rect.fromCenter(center: Offset(0, -r * 0.84), width: k, height: k),
        Paint()..color = Colors.black);
    canvas.drawRect(
        Rect.fromCenter(center: Offset(0, -r * 0.84 - k * 0.18), width: k, height: k * 0.14),
        Paint()..color = NibrasColors.gold);
    canvas.restore();
    canvas.drawCircle(c, r * 0.06, Paint()..color = NibrasColors.goldLight);
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.qibla != qibla;
}
