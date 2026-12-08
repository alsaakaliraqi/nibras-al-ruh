import 'package:material_ui/material_ui.dart';

/// هوية نبراس الروح: أخضر زمردي + ذهبي + عاجي، بطابع ثلاثي الأبعاد (عمق وظلال)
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

/// بطاقة بارزة بحافة ذهبية وظل سفلي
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
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: depthShadow(),
      ),
      child: child,
    );
  }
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
