import 'package:material_ui/material_ui.dart';

import '../data/duas.dart';
import '../data/ziyarat.dart';
import '../l10n/strings.dart';
import 'amal_screen.dart';
import 'prayer_view.dart';
import 'theme.dart';

/// قسم الزيارات: مجموعات حسب الشهر (رجب، شعبان، رمضان)
class ZiyaratScreen extends StatelessWidget {
  const ZiyaratScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return NibrasPage(
      title: s.t('secZiyarat'),
      child: ListView(padding: const EdgeInsets.fromLTRB(14, 14, 14, 28), children: [
        for (final g in Ziyarat.groups) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
            child: Text(s.hMonth(g.month),
                style: const TextStyle(
                    color: NibrasColors.goldLight, fontSize: 19, fontWeight: FontWeight.w900)),
          ),
          for (final id in g.ids) ...[
            GestureDetector(
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => ZiyaraScreen(id: id))),
              child: DepthCard(
                gradient: emeraldGradient,
                borderColor: NibrasColors.gold,
                child: Row(children: [
                  const Icon(Icons.mosque, color: NibrasColors.goldLight),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(s.t('zy_$id'),
                        style: const TextStyle(
                            color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 16, color: NibrasColors.goldLight),
                ]),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ]),
    );
  }
}

/// صفحة زيارة واحدة بنفس بطاقات الأدعية (حجم النص والعدّاد)
class ZiyaraScreen extends StatefulWidget {
  final String id;
  const ZiyaraScreen({super.key, required this.id});
  @override
  State<ZiyaraScreen> createState() => _ZiyaraScreenState();
}

class _ZiyaraScreenState extends State<ZiyaraScreen> {
  late final Future<DuaText> _z = DuaText.loadFrom('ziyarat', widget.id);

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return FutureBuilder<DuaText>(
      future: _z,
      builder: (context, snap) {
        if (!snap.hasData) {
          return NibrasPage(
            title: s.t('zy_${widget.id}'),
            child: const Center(child: CircularProgressIndicator(color: NibrasColors.goldLight)),
          );
        }
        return AmalItemsScreen(
          title: s.t('zy_${widget.id}'),
          sections: [('', snap.data!.items)],
        );
      },
    );
  }
}
