import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// تعديل التاريخ الهجري بالأيام (−3 إلى +3) حتى يطابق ثبوت الهلال عند مرجع المستخدم.
/// التعديل ثابت ولا يتصفّر تلقائياً. كلمة «متوقع» تبقى على الشهر الحالي لحد ما يضغط المستخدم «مطابق».
class HijriOffset extends ChangeNotifier {
  HijriOffset._();
  static final instance = HijriOffset._();

  static const min = -3, max = 3;

  SharedPreferences? _p;
  int _value = 0;
  String? _ack;

  int get value => _value;

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    _value = (_p!.getInt('hijri_offset') ?? 0).clamp(min, max);
    _ack = _p!.getString('hijri_ack');
  }

  Future<void> set(int v) async {
    v = v.clamp(min, max);
    if (v == _value) return;
    _value = v;
    await _p?.setInt('hijri_offset', v);
    notifyListeners();
  }

  /// هل بداية الشهر محسومة؟ الأشهر اللي خلصت محسومة، والشهر الحالي يُحسم لما يجاوب المستخدم
  /// على «مطابق»، والأشهر الجاية تبقى «متوقعة».
  bool settled(int year, int month, {required int todayYear, required int todayMonth}) {
    if (year != todayYear) return year < todayYear;
    if (month != todayMonth) return month < todayMonth;
    return _ack == '$year-$month';
  }

  Future<void> ack(int year, int month) async {
    _ack = '$year-$month';
    await _p?.setString('hijri_ack', _ack!);
    notifyListeners();
  }
}
