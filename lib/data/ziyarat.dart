/// الزيارات المشهورة مرتبة حسب أقرب المناسبات: رجب ثم شعبان ثم شهر رمضان.
/// النصوص في assets/data/ziyarat/ وهي مطابقة للطبعة المطبوعة من مفاتيح الجنان.
class ZiyaraGroup {
  final int month; // الشهر الهجري
  final List<String> ids;
  const ZiyaraGroup(this.month, this.ids);
}

class Ziyarat {
  static const groups = [
    ZiyaraGroup(7, ['rajabiyya', 'husayn_rajab', 'ghufayla', 'mabath']),
    ZiyaraGroup(8, ['husayn_shaban']),
    ZiyaraGroup(9, ['husayn_qadr']),
  ];

  static List<String> get all => [for (final g in groups) ...g.ids];
}
