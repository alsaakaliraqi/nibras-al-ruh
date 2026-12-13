import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import 'duas_screen.dart';
import 'theme.dart';
import 'ziyarat_screen.dart';

/// أزرار تفتح الدعاء أو الزيارة المذكورة في العمل مباشرة
class RefLinks extends StatelessWidget {
  final List<String> refs;
  const RefLinks({super.key, required this.refs});

  static String labelKey(String ref) {
    final p = ref.split(':');
    return p[0] == 'duas' ? 'dua_${p[1]}' : 'zy_${p[1]}';
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(spacing: 8, runSpacing: 8, children: [
        for (final r in refs)
          GestureDetector(
            onTap: () {
              final p = r.split(':');
              Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) =>
                      p[0] == 'duas' ? DuaScreen(id: p[1]) : ZiyaraScreen(id: p[1])));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                gradient: emeraldGradient,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: NibrasColors.gold),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(r.startsWith('duas') ? Icons.menu_book : Icons.mosque,
                    size: 18, color: NibrasColors.goldLight),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(s.t(labelKey(r)),
                      style: const TextStyle(
                          color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.arrow_forward_ios, size: 12, color: NibrasColors.goldLight),
              ]),
            ),
          ),
      ]),
    );
  }
}
