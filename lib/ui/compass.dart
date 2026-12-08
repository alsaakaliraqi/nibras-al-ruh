import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import 'theme.dart';

/// اتجاه الجهاز من الشمال الجغرافي.
/// iOS يعطي الاتجاه الجغرافي مباشرة (trueHeading).
/// أندرويد يعطي الاتجاه المغناطيسي، فنضيف الانحراف المغناطيسي من نموذج أندرويد المدمج.
class HeadingSource {
  static const _ch = MethodChannel('nibras/geomag');

  static Future<double> declination(double lat, double lng) async {
    if (defaultTargetPlatform != TargetPlatform.android) return 0;
    try {
      final v = await _ch.invokeMethod<double>(
          'declination', {'lat': lat, 'lng': lng, 'alt': 0.0});
      return v ?? 0;
    } catch (_) {
      return 0;
    }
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
  StreamSubscription<CompassEvent>? _sub;
  double? _heading; // من الشمال الجغرافي
  double? _accuracy;
  double _decl = 0;
  double _turns = 0; // دوران تراكمي حتى ما يلف القرص دورة كاملة عند المرور بـ 0/360
  bool _noSensor = false;

  @override
  void initState() {
    super.initState();
    HeadingSource.declination(widget.lat, widget.lng)
        .then((d) => mounted ? setState(() => _decl = d) : null);
    final s = FlutterCompass.events;
    if (s == null) {
      _noSensor = true;
    } else {
      _sub = s.listen((e) {
        if (e.heading == null) {
          setState(() => _noSensor = true);
          return;
        }
        final h = (e.heading! + _decl + 360) % 360;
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
      });
    }
  }

  @override
  void dispose() {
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
      // مؤشر ثابت أعلى القرص = اتجاه مقدمة الجهاز
      const Icon(Icons.arrow_drop_down, color: NibrasColors.goldLight, size: 36),
      dial,
      const SizedBox(height: 18),
      Text(guidance,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: aligned ? NibrasColors.goldLight : Colors.white)),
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
          gradient: RadialGradient(
              colors: [NibrasColors.emeraldLight, NibrasColors.emeraldDark]),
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
    // علامات الدرجات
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
    // الاتجاهات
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
    // إبرة القبلة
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
          ..shader = goldGradient
              .createShader(Rect.fromCircle(center: Offset.zero, radius: r)));
    // الكعبة عند رأس الإبرة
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
