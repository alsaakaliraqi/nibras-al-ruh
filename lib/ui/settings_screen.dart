import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/locale_controller.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../services/prayer_notifications.dart';
import 'notifications_screen.dart';
import 'theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _notif = PrayerNotifications.instance;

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

        // ───── اللغة ─────
        DepthCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.language, color: NibrasColors.emerald),
              title: Text(s.t('language'),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            const Divider(height: 1),
            _langOption(null, s.t('deviceLang'), chosen == null),
            for (final l in supportedLangs) _langOption(l.code, l.nativeName, chosen == l.code),
          ]),
        ),
        const SizedBox(height: 14),

        // ───── عن التطبيق + بصمة وزان ─────
        DepthCard(
          child: Column(children: [
            Text(s.t('about'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(s.t('aboutText'), textAlign: TextAlign.center),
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
      },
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
