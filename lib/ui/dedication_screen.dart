import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';
import 'theme.dart';

/// شاشة الإهداء: تظهر عند كل فتح للتطبيق، ثم تنتقل للرئيسية تلقائياً أو بالضغط
class DedicationScreen extends StatefulWidget {
  const DedicationScreen({super.key});
  @override
  State<DedicationScreen> createState() => _DedicationScreenState();
}

class _DedicationScreenState extends State<DedicationScreen> {
  Timer? _timer;
  bool _left = false;

  static const _names = ['ded1', 'ded2', 'ded3'];

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 6), _continue);
  }

  Future<void> _continue() async {
    if (_left || !mounted) return;
    _left = true;
    _timer?.cancel();
    // أول تشغيل: طريقة الاستخدام قبل الرئيسية
    final onboarded = await OnboardingScreen.done();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 600),
      pageBuilder: (_, _, _) => onboarded ? const HomeScreen() : const OnboardingScreen(),
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    // اتجاه النص يتبع لغة التطبيق (مضبوط على مستوى التطبيق)
    final latin = !s.rtl;
    return Directionality(
      textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _continue,
          child: Container(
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
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: DepthCard(
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.auto_awesome, color: NibrasColors.gold, size: 30),
                          const SizedBox(height: 12),
                          Text(
                            '${s.t('dedTitle')}:',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontFamily: latin ? 'Cairo' : 'Amiri',
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: NibrasColors.emerald,
                                height: 1.6),
                          ),
                          const SizedBox(height: 18),
                          for (final n in _names)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(children: [
                                const Icon(Icons.brightness_1, size: 8, color: NibrasColors.gold),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(s.t(n),
                                      style: TextStyle(
                                          fontFamily: latin ? 'Cairo' : 'Amiri',
                                          fontSize: 21,
                                          color: NibrasColors.charcoal,
                                          height: 1.5)),
                                ),
                              ]),
                            ),
                          const SizedBox(height: 16),
                          Text(s.t('dedDua'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontFamily: latin ? 'Cairo' : 'Amiri',
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: NibrasColors.emerald,
                                  height: 1.5)),
                          const SizedBox(height: 22),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: NibrasColors.emerald,
                              padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 12),
                            ),
                            onPressed: _continue,
                            child: Text(s.t('continue'),
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
