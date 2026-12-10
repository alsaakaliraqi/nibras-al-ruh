import 'package:material_ui/material_ui.dart';

/// هوية نبراس المسلم: أخضر زمردي + ذهبي + عاجي، بطابع ثلاثي الأبعاد (عمق وظلال)
class NibrasColors {
  static const emerald = Color(0xFF1F4E3D);
  static const emeraldDark = Color(0xFF143628);
  static const emeraldLight = Color(0xFF2E6B54);
  static const gold = Color(0xFFC9A227);
  static const goldLight = Color(0xFFE9CF6B);
  static const ivory = Color(0xFFF6F3EC);
  static const ivoryDark = Color(0xFFE9E2D0);
  static const charcoal = Color(0xFF2B2B2B);
}

class NibrasTheme {
  static ThemeData light() => ThemeData(
        useMaterial3: true,
        fontFamily: 'Cairo',
        colorScheme: ColorScheme.fromSeed(
          seedColor: NibrasColors.emerald,
          primary: NibrasColors.emerald,
          secondary: NibrasColors.gold,
          surface: NibrasColors.ivory,
        ),
        scaffoldBackgroundColor: NibrasColors.emeraldDark,
      );
}

/// ظلال متعددة الطبقات تعطي إحساس العمق (3D) بدون تكلفة أداء
List<BoxShadow> depthShadow({Color tint = Colors.black, double strength = 1}) => [
      BoxShadow(
          color: tint.withValues(alpha: 0.25 * strength),
          blurRadius: 18,
          offset: const Offset(0, 10)),
      BoxShadow(
          color: tint.withValues(alpha: 0.15 * strength),
          blurRadius: 4,
          offset: const Offset(0, 2)),
    ];

/// بطاقة بارزة بطابع ثلاثي الأبعاد:
/// ظل سفلي متعدد الطبقات + إضاءة علوية + حافة مشطوفة (فاتحة فوق، غامقة تحت) + ظل داخلي خفيف
class DepthCard extends StatelessWidget {
  final Widget child;
  final Gradient gradient;
  final Color borderColor;
  final EdgeInsetsGeometry padding;
  final double radius;

  const DepthCard({
    super.key,
    required this.child,
    this.gradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFFFDF7), NibrasColors.ivoryDark],
    ),
    this.borderColor = const Color(0x66C9A227),
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(borderRadius: r, boxShadow: depthShadow()),
      child: ClipRRect(
        borderRadius: r,
        child: Stack(children: [
          // الجسم
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: gradient))),
          // ظل داخلي سفلي (يعطي إحساس السُمك)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.55, 1.0],
                  colors: [
                    Colors.white.withValues(alpha: 0.38),
                    Colors.white.withValues(alpha: 0.0),
                    Colors.black.withValues(alpha: 0.14),
                  ],
                ),
              ),
            ),
          ),
          // حافة مشطوفة: لمعة فوق وظل تحت
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _BevelPainter(radius, borderColor)),
            ),
          ),
          Padding(padding: padding, child: child),
        ]),
      ),
    );
  }
}

class _BevelPainter extends CustomPainter {
  final double radius;
  final Color border;
  _BevelPainter(this.radius, this.border);

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(
        Offset.zero & size, Radius.circular(radius)).deflate(0.8);
    // إطار ذهبي
    canvas.drawRRect(rr, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = border);
    // لمعة علوية
    canvas.drawRRect(rr.deflate(1.6), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.85),
          Colors.white.withValues(alpha: 0.0),
          Colors.black.withValues(alpha: 0.18),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Offset.zero & size));
  }

  @override
  bool shouldRepaint(_BevelPainter old) =>
      old.radius != radius || old.border != border;
}

/// نقوش هندسية (نجمة ثمانية) خفيفة جداً بالخلفية
class GeometricPatternPainter extends CustomPainter {
  const GeometricPatternPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = NibrasColors.gold.withValues(alpha: 0.07);
    const step = 56.0;
    for (double y = 0; y < size.height + step; y += step) {
      for (double x = 0; x < size.width + step; x += step) {
        final c = Offset(x, y);
        final a = Rect.fromCenter(center: c, width: 28, height: 28);
        canvas.drawRect(a, p);
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(0.785398);
        canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: 28, height: 28), p);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

const goldGradient = LinearGradient(
  begin: Alignment.topRight,
  end: Alignment.bottomLeft,
  colors: [NibrasColors.goldLight, NibrasColors.gold, Color(0xFFA8841B)],
);

const emeraldGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [NibrasColors.emeraldLight, NibrasColors.emerald],
);
