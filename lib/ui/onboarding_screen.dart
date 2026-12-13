import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/prayer_calc.dart';
import '../l10n/strings.dart';
import '../services/prayer_notifications.dart';
import 'home_screen.dart';
import 'prayer_view.dart';
import 'theme.dart';

/// طريقة الاستخدام: تظهر مرة واحدة بأول تشغيل (بعد الإهداء)، وتنفتح بعدين من الإعدادات.
/// خمس شاشات: الترحيب، المذهب، المواقيت والموقع، التاريخ الهجري، التنبيهات.
class OnboardingScreen extends StatefulWidget {
  /// true: مفتوحة من الإعدادات، فتنغلق بالرجوع بدل الانتقال للرئيسية
  final bool fromSettings;
  const OnboardingScreen({super.key, this.fromSettings = false});

  static const doneKey = 'onboarded';

  static Future<bool> done() async =>
      (await SharedPreferences.getInstance()).getBool(doneKey) ?? false;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;
  bool _locOk = false, _notifOk = false;
  static const _count = 5;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() => _pages.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOut);

  Future<void> _finish() async {
    await (await SharedPreferences.getInstance()).setBool(OnboardingScreen.doneKey, true);
    if (!mounted) return;
    if (widget.fromSettings) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
    }
  }

  Future<void> _askLocation() async {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (mounted) {
      setState(() => _locOk =
          perm == LocationPermission.whileInUse || perm == LocationPermission.always);
    }
  }

  Future<void> _askNotifications() async {
    final lang = S.of(context).lang;
    final n = PrayerNotifications.instance;
    final ok = await n.requestPermission();
    if (ok) {
      for (final pr in PrayerCalc.instance.prayers) {
        await n.setEnabled(pr, true, lang);
      }
    }
    if (mounted) setState(() => _notifOk = ok);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final last = _page == _count - 1;
    return Scaffold(
      body: NibrasBackground(
        child: SafeArea(
          child: Column(children: [
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _welcome(s),
                  _madhhab(s),
                  _location(s),
                  _hijri(s),
                  _notifications(s),
                ],
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < _count; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: i == _page ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _page ? NibrasColors.goldLight : const Color(0x66FFFFFF),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: NibrasColors.gold,
                      foregroundColor: NibrasColors.emeraldDark,
                      padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: last ? _finish : _next,
                  child: Text(s.t(last ? 'obStart' : 'obNext'),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ───── شاشة واحدة: أيقونة وعنوان ومحتوى داخل بطاقة ─────
  Widget _frame(IconData icon, String title, List<Widget> body) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
        children: [
          Icon(icon, size: 54, color: NibrasColors.goldLight),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: NibrasColors.goldLight, fontSize: 24, fontWeight: FontWeight.w900, height: 1.4)),
          const SizedBox(height: 18),
          DepthCard(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: body),
          ),
        ],
      );

  static const _body = TextStyle(fontSize: 16, height: 1.7, color: NibrasColors.charcoal);

  Widget _permButton(String label, String doneLabel, bool ok, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: ok
            ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.check_circle, color: NibrasColors.emerald),
                const SizedBox(width: 6),
                Text(doneLabel,
                    style: const TextStyle(color: NibrasColors.emerald, fontWeight: FontWeight.w800)),
              ])
            : FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: NibrasColors.emerald, padding: const EdgeInsets.symmetric(vertical: 12)),
                onPressed: onTap,
                child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
      );

  Widget _welcome(S s) => _frame(Icons.mosque, s.t('ob1Title'), [
        Text(s.t('ob1Body'), textAlign: TextAlign.center, style: _body.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Text(s.t('ob1Items'), style: _body),
      ]);

  Widget _madhhab(S s) => ListenableBuilder(
        listenable: PrayerCalc.instance,
        builder: (context, _) {
          final sunni = PrayerCalc.instance.sunni;
          Widget opt(String title, String sub, bool selected, String id) => InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () async {
                  await PrayerCalc.instance.set(madhhab: id);
                  if (_notifOk && context.mounted) {
                    await PrayerNotifications.instance.reschedule(S.of(context).lang);
                  }
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: selected ? NibrasColors.gold : const Color(0x33000000), width: selected ? 2 : 1),
                  ),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                        color: selected ? NibrasColors.gold : Colors.black38),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 4),
                        Text(sub, style: _body.copyWith(fontSize: 14.5)),
                      ]),
                    ),
                  ]),
                ),
              );
          return _frame(Icons.access_time_filled, s.t('ob2Title'), [
            opt(s.t('jafari'), s.t('ob2JafariSub'), !sunni, 'jafari'),
            if (PrayerCalc.sunniEnabled) opt(s.t('sunni'), s.t('ob2SunniSub'), sunni, 'sunni'),
            Text(s.t('ob2Hint'), style: _body.copyWith(fontSize: 14, color: Colors.black54)),
          ]);
        },
      );

  Widget _location(S s) => _frame(Icons.my_location, s.t('ob3Title'), [
        Text(s.t('ob3Body'), style: _body),
        const SizedBox(height: 12),
        Text(s.t('ob3WhyTitle'), style: _body.copyWith(fontWeight: FontWeight.w900)),
        Text(s.t('ob3Why'), style: _body),
        _permButton(s.t('ob3Btn'), s.t('ob3Done'), _locOk, _askLocation),
      ]);

  Widget _hijri(S s) => _frame(Icons.nightlight_round, s.t('ob4Title'), [
        Text(s.t('ob4Body'), style: _body),
      ]);

  Widget _notifications(S s) => _frame(Icons.notifications_active, s.t('ob5Title'), [
        Text(s.t('ob5Body'), style: _body),
        _permButton(s.t('ob5Btn'), s.t('ob5Done'), _notifOk, _askNotifications),
      ]);
}
