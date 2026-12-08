import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../main.dart';
import 'theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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
        DepthCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.language, color: NibrasColors.emerald),
              title: Text(s.t('language'),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            const Divider(height: 1),
            _option(context, null, s.t('deviceLang'), chosen == null),
            for (final l in supportedLangs)
              _option(context, l.code, l.nativeName, chosen == l.code),
          ]),
        ),
        if (s.lang != 'ar') ...[
          const SizedBox(height: 12),
          Text(s.t('eventsArabicNote'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xAAFFFFFF), fontSize: 12)),
        ],
      ],
    );
  }

  Widget _option(BuildContext context, String? code, String label, bool selected) {
    return ListTile(
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: selected
          ? const Icon(Icons.check_circle, color: NibrasColors.gold)
          : const Icon(Icons.circle_outlined, color: Colors.black26),
      onTap: () => localeController.set(code),
    );
  }
}
