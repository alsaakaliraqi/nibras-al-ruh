/// حزمة نصوص لغة واحدة. كل لغة بملف مستقل داخل lib/l10n/langs/
class LangPack {
  final Map<String, String> strings;
  final List<String> weekdays; // الاثنين .. الأحد
  final List<String> gregorianMonths; // 12
  final List<String> hijriMonths; // 12

  const LangPack({
    required this.strings,
    required this.weekdays,
    required this.gregorianMonths,
    required this.hijriMonths,
  });
}
