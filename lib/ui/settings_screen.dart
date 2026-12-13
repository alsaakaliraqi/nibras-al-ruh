import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/hijri_offset.dart';
import '../engine/prayer_calc.dart';
import '../l10n/locale_controller.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../services/prayer_notifications.dart';
import 'hijri_offset_screen.dart';
import 'notifications_screen.dart';
import 'onboarding_screen.dart';
import 'prayer_view.dart';
import 'theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final chosen = localeController.value?.languageCode;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(s.t('tabSettings'),
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: NibrasColors.goldLight, fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),

        // ───── تنبيهات الأذان: شاشة مستقلة ─────
        DepthCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            leading: const Icon(Icons.notifications_active, color: NibrasColors.emerald),
            title: Text(s.t('notifications'),
                style: const TextStyle(fontWeight: FontWeight.w800)),
            trailing: Icon(s.rtl ? Icons.chevron_left : Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationsScreen())),
          ),
        ),
        const SizedBox(height: 14),

        // ───── المذهب: سطر يفتح صفحة مواقيت الصلاة (مخفي لحين مطابقة الوضع السني) ─────
        if (PrayerCalc.sunniEnabled) ListenableBuilder(
          listenable: PrayerCalc.instance,
          builder: (context, _) {
            final c = PrayerCalc.instance;
            return DepthCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: ListTile(
                leading: const Icon(Icons.access_time_filled, color: NibrasColors.emerald),
                title: Text(s.t('madhhab'), style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(c.sunni ? '${s.t('sunni')} · ${s.t('m_${c.method}')}' : s.t('jafari')),
                trailing: Icon(s.rtl ? Icons.chevron_left : Icons.chevron_right),
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const MadhhabScreen())),
              ),
            );
          },
        ),
        if (PrayerCalc.sunniEnabled) const SizedBox(height: 14),

        // ───── تعديل التاريخ الهجري حسب ثبوت الهلال ─────
        ListenableBuilder(
          listenable: HijriOffset.instance,
          builder: (context, _) => DepthCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: ListTile(
              leading: const Icon(Icons.nightlight_round, color: NibrasColors.emerald),
              title: Text(s.t('hijriAdj'), style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(offsetLabel(s, HijriOffset.instance.value)),
              trailing: Icon(s.rtl ? Icons.chevron_left : Icons.chevron_right),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const HijriOffsetScreen())),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // ───── اللغة: سطر يفتح صفحة الاختيار ─────
        DepthCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            leading: const Icon(Icons.language, color: NibrasColors.emerald),
            title: Text(s.t('language'), style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(chosen == null
                ? s.t('deviceLang')
                : supportedLangs.firstWhere((l) => l.code == chosen).nativeName),
            trailing: Icon(s.rtl ? Icons.chevron_left : Icons.chevron_right),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const LanguageScreen()))
                .then((_) => setState(() {})),
          ),
        ),
        const SizedBox(height: 14),

        // ───── طريقة الاستخدام ─────
        DepthCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            leading: const Icon(Icons.menu_book, color: NibrasColors.emerald),
            title: Text(s.t('obGuide'), style: const TextStyle(fontWeight: FontWeight.w800)),
            trailing: Icon(s.rtl ? Icons.chevron_left : Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const OnboardingScreen(fromSettings: true))),
          ),
        ),
        const SizedBox(height: 14),

        // ───── عن التطبيق + بصمة وزان ─────
        DepthCard(
          child: Column(children: [
            Text(s.t('about'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(s.t('aboutText'), textAlign: TextAlign.center),
            const SizedBox(height: 10),
            Text(s.t('aboutRelease'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w700, height: 1.6)),
          ]),
        ),
        const SizedBox(height: 14),

        // ───── المصادر وتراخيصها ─────
        DepthCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(s.t('srcTitle'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(s.t('srcQuran')),
            // شرط مشروع Tanzil: رابط إلى tanzil.net ليتابع المستخدم التحديثات
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(Icons.open_in_new, size: 18),
                label: const Text('tanzil.net', textDirection: TextDirection.ltr),
                onPressed: () => launchUrl(Uri.parse('https://tanzil.net'),
                    mode: LaunchMode.externalApplication),
              ),
            ),
            Text(s.t('srcFont')),
            const SizedBox(height: 6),
            Text(s.t('tqSource')),
          ]),
        ),
        const SizedBox(height: 22),
        const WizanSignature(),
      ],
    );
  }

}

/// صفحة اختيار اللغة: لغة الجهاز (الافتراضي) أو إحدى اللغات المدعومة
class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});
  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  final _notif = PrayerNotifications.instance;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final chosen = localeController.value?.languageCode;
    return NibrasPage(
      title: s.t('language'),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        DepthCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            _langOption(null, s.t('deviceLang'), chosen == null),
            const Divider(height: 1),
            for (final l in supportedLangs) _langOption(l.code, l.nativeName, chosen == l.code),
          ]),
        ),
      ]),
    );
  }

  Widget _langOption(String? code, String label, bool selected) {
    return ListTile(
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: selected
          ? const Icon(Icons.check_circle, color: NibrasColors.gold)
          : const Icon(Icons.circle_outlined, color: Colors.black26),
      onTap: () async {
        await localeController.set(code);
        final lang = LocaleController.resolveCode(code);
        await _notif.reschedule(lang);
        if (mounted) setState(() {});
      },
    );
  }
}

/// صفحة المذهب: جعفري (الافتراضي) أو سني مع طريقة الحساب وطريقة العصر
class MadhhabScreen extends StatelessWidget {
  const MadhhabScreen({super.key});

  Future<void> _apply(BuildContext context, {String? madhhab, String? method, bool? hanafi}) async {
    final lang = S.of(context).lang;
    await PrayerCalc.instance.set(madhhab: madhhab, method: method, hanafiAsr: hanafi);
    await PrayerNotifications.instance.reschedule(lang);
  }

  Widget _radio(String label, bool selected, VoidCallback onTap, {String? sub}) => ListTile(
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: sub == null ? null : Text(sub),
        trailing: selected
            ? const Icon(Icons.check_circle, color: NibrasColors.gold)
            : const Icon(Icons.circle_outlined, color: Colors.black26),
        onTap: onTap,
      );

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return NibrasPage(
      title: s.t('madhhab'),
      child: ListenableBuilder(
        listenable: PrayerCalc.instance,
        builder: (context, _) {
          final c = PrayerCalc.instance;
          Widget head(String k) => Padding(
                padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                child: Text(s.t(k),
                    style: const TextStyle(
                        color: NibrasColors.goldLight, fontSize: 17, fontWeight: FontWeight.w800)),
              );
          return ListView(padding: const EdgeInsets.all(16), children: [
            DepthCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(children: [
                _radio(s.t('jafari'), !c.sunni, () => _apply(context, madhhab: 'jafari'),
                    sub: s.t('source').split('\n').first),
                const Divider(height: 1),
                _radio(s.t('sunni'), c.sunni, () => _apply(context, madhhab: 'sunni')),
              ]),
            ),
            if (c.sunni) ...[
              head('calcMethod'),
              DepthCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(children: [
                  for (final m in SunniMethod.all)
                    _radio(s.t('m_${m.id}'), c.method == m.id, () => _apply(context, method: m.id),
                        sub: s.t('md_${m.id}')),
                ]),
              ),
              const SizedBox(height: 12),
              // ليش تختلف المواقيت بين الطرق والتطبيقات
              DepthCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(Icons.info_outline, color: NibrasColors.emerald),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(s.t('calcWhy'),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  Text(s.t('calcWhyText'), style: const TextStyle(height: 1.6)),
                ]),
              ),
              head('asrMethod'),
              DepthCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(children: [
                  _radio(s.t('asrShafii'), !c.hanafiAsr, () => _apply(context, hanafi: false)),
                  const Divider(height: 1),
                  _radio(s.t('asrHanafi'), c.hanafiAsr, () => _apply(context, hanafi: true)),
                ]),
              ),
            ],
          ]);
        },
      ),
    );
  }
}

/// بصمة وزان: الشعار الرسمي كما هو (بدون أي تعديل) مع الاسم
class WizanSignature extends StatelessWidget {
  const WizanSignature({super.key});
  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Column(children: [
      Text(s.t('craftedBy'),
          style: const TextStyle(color: Color(0xAAFFFFFF), fontSize: 12)),
      const SizedBox(height: 8),
      Row(mainAxisSize: MainAxisSize.min, textDirection: TextDirection.ltr, children: [
        Image.asset('assets/branding/wizan-app-icon.png', width: 34, height: 34),
        const SizedBox(width: 8),
        const Text('Wizan',
            style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5)),
      ]),
      const SizedBox(height: 10),
      const Text('م. أحمد كاظم آل كسار',
          textDirection: TextDirection.rtl,
          style: TextStyle(
              color: NibrasColors.goldLight, fontSize: 16, fontWeight: FontWeight.w700)),
      const SizedBox(height: 2),
      const Text('En. Ahmed Kadhim Kareem',
          textDirection: TextDirection.ltr,
          style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 14, fontWeight: FontWeight.w600)),
    ]);
  }
}
