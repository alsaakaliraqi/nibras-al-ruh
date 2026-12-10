import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// المفضلة: يختار المستخدم ما يضيفه من الأقسام.
/// تُحفظ على الجهاز فقط (بلا حساب ولا إرسال بيانات).
/// المعرّف بصيغة `section:ID`، ولاحقاً `dua:ID` و`ziyara:ID`… لعناصر الأقسام.
class Favorites extends ChangeNotifier {
  Favorites._();
  static final instance = Favorites._();

  static const _key = 'favorites';
  final List<String> _ids = [];
  bool _loaded = false;

  List<String> get ids => List.unmodifiable(_ids);
  bool contains(String id) => _ids.contains(id);

  Future<void> load() async {
    if (_loaded) return;
    final p = await SharedPreferences.getInstance();
    _ids
      ..clear()
      ..addAll(p.getStringList(_key) ?? const []);
    _loaded = true;
    notifyListeners();
  }

  /// يضيف أو يزيل. يرجع true إذا صار العنصر بالمفضلة.
  Future<bool> toggle(String id) async {
    final added = !_ids.remove(id);
    if (added) _ids.add(id);
    notifyListeners();
    await (await SharedPreferences.getInstance()).setStringList(_key, _ids);
    return added;
  }
}
