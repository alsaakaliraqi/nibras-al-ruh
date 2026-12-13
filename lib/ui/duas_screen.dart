import 'package:material_ui/material_ui.dart';

import '../data/duas.dart';
import '../l10n/strings.dart';
import 'amal_screen.dart';
import 'prayer_view.dart';
import 'theme.dart';

/// قسم الأدعية: قائمة الأدعية المشهورة من مفاتيح الجنان
class DuasScreen extends StatelessWidget {
  const DuasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final ids = DuaText.ready;
    return NibrasPage(
      title: s.t('secDuas'),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        itemCount: ids.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final id = ids[i];
          return GestureDetector(
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => DuaScreen(id: id))),
            child: DepthCard(
              gradient: emeraldGradient,
              borderColor: NibrasColors.gold,
              child: Row(children: [
                const Icon(Icons.menu_book, color: NibrasColors.goldLight),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(s.t('dua_$id'),
                      style: const TextStyle(
                          color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                ),
                const Icon(Icons.arrow_forward_ios, size: 16, color: NibrasColors.goldLight),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/// صفحة دعاء واحد، بنفس بطاقات التعقيبات وأعمال الشهور (حجم النص، والعدّاد)
class DuaScreen extends StatefulWidget {
  final String id;
  const DuaScreen({super.key, required this.id});
  @override
  State<DuaScreen> createState() => _DuaScreenState();
}

class _DuaScreenState extends State<DuaScreen> {
  late final Future<DuaText?> _dua = DuaText.load(widget.id);

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return FutureBuilder<DuaText?>(
      future: _dua,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return NibrasPage(
            title: s.t('dua_${widget.id}'),
            child: const Center(child: CircularProgressIndicator(color: NibrasColors.goldLight)),
          );
        }
        final d = snap.data;
        return AmalItemsScreen(
          title: s.t('dua_${widget.id}'),
          sections: d == null ? const [] : [('', d.items)],
          emptyText: s.t('soon'),
        );
      },
    );
  }
}
