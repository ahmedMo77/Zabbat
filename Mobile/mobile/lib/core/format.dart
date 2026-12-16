const _days = [
  'الإثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];
const _months = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

String timeOf(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'ص' : 'م'}';
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String dayLabel(DateTime d, [DateTime? now]) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = day.difference(today).inDays;
  if (diff == 0) return 'النهارده';
  if (diff == 1) return 'بكرة';
  if (diff == -1) return 'امبارح';
  return '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';
}

String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

String dayName(DateTime d) => _days[d.weekday - 1];

String egp(num n) => '${n.round()} جنيه';

/// "2 hours ago" and similar, with correct Arabic pluralisation.
String _count(int n, String one, String two, String few, String many) {
  if (n == 1) return one;
  if (n == 2) return two;
  if (n <= 10) return '$n $few';
  return '$n $many';
}

/// Greeting by local hour: good morning before noon, good evening after.
String greeting([DateTime? now]) {
  final h = (now ?? DateTime.now()).hour;
  return h >= 5 && h < 12 ? 'صباح الخير' : 'مساء الخير';
}

/// Today's job count with correct Arabic plural: one job, two jobs, 3 jobs.
/// The technician's open jobs. The line does not say "today", because a job without an arrival
/// time has no day, and calling it today's work would be a claim the data does not support.
String openJobsLine(int n) {
  if (n <= 0) return 'مفيش شغل مفتوح عندك دلوقتي';
  if (n == 1) return 'عندك شغلة واحدة مفتوحة';
  if (n == 2) return 'عندك شغلتين مفتوحتين';
  if (n <= 10) return 'عندك $n شغلات مفتوحة';
  return 'عندك $n شغلة مفتوحة';
}

String todayJobsLine(int n) {
  if (n <= 0) return 'مفيش شغل مجدول النهارده';
  if (n == 1) return 'عندك شغلة واحدة النهارده';
  if (n == 2) return 'عندك شغلتين النهارده';
  if (n <= 10) return 'عندك $n شغلات النهارده';
  return 'عندك $n شغلة النهارده';
}

String ago(DateTime d, [DateTime? now]) {
  final diff = (now ?? DateTime.now()).difference(d);
  if (diff.inMinutes < 1) return 'دلوقتي';
  if (diff.inMinutes < 60)
    return 'من ${_count(diff.inMinutes, 'دقيقة', 'دقيقتين', 'دقايق', 'دقيقة')}';
  if (diff.inHours < 24)
    return 'من ${_count(diff.inHours, 'ساعة', 'ساعتين', 'ساعات', 'ساعة')}';
  if (diff.inDays == 1) return 'امبارح';
  return 'من ${_count(diff.inDays, 'يوم', 'يومين', 'أيام', 'يوم')}';
}

/// Email validation (general shape: something@something.something).
String? emailError(String raw) {
  final v = raw.trim();
  if (v.isEmpty) return 'اكتب الإيميل';
  if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(v)) return 'الإيميل مش صحيح';
  return null;
}

String? passwordError(String raw, {bool forNew = false}) {
  if (raw.isEmpty) return 'اكتب الباسورد';
  if (raw.length < 6) return 'الباسورد لازم 6 حروف أو أرقام على الأقل';
  if (forNew && raw.length > 100) return 'الباسورد طويل زيادة';
  return null;
}

/// Strips spaces, dashes and brackets so the number is stored in its canonical form.
String normalizePhone(String raw) => raw.replaceAll(RegExp(r'[\s\-()]'), '');

/// Contact numbers: an Egyptian mobile of 11 digits starting 01, or a landline/international number of 8 to 15 digits.
String? phoneError(String raw) {
  final v = normalizePhone(raw);
  if (v.isEmpty) return 'اكتب رقم الموبايل';
  if (!RegExp(r'^\+?[0-9]+$').hasMatch(v)) return 'الرقم لازم أرقام بس';
  final digits = v.replaceAll('+', '');
  if (digits.startsWith('01') && digits.length != 11)
    return 'رقم الموبايل لازم 11 رقم ويبدأ بـ 01';
  if (digits.length < 8) return 'الرقم قصير زيادة';
  if (digits.length > 15) return 'الرقم طويل زيادة';
  return null;
}

/// Rating count with correct Arabic pluralisation: one rating, two ratings, 3 to 10 ratings.
String ratingsCountLabel(int n) {
  if (n == 1) return 'تقييم واحد';
  if (n == 2) return 'تقييمين';
  if (n >= 3 && n <= 10) return '$n تقييمات';
  return '$n تقييم';
}
