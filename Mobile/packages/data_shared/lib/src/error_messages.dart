/// Arabic messages for the error codes the auth flow depends on. These win over any server text.
const arabicByCode = <String, String>{
  'invalid_credentials': 'الإيميل أو الباسورد غلط.',
  'account_locked': 'الحساب اتقفل مؤقتًا بعد محاولات دخول غلط. جرّب تاني بعد ربع ساعة.',
  'network_throttled': 'محاولات دخول غلط كتير من الشبكة دي. جرّب تاني بعد ربع ساعة.',
  'password_change_required': 'لازم تغيّر الباسورد الأول.',
  'email_not_verified': 'الإيميل ده لسه ما اتأكدش. اكتب الكود اللي بعتناه، أو ابعته تاني.',
};

/// Shown only when the server sent no text of its own.
const genericServerError = 'حصلت مشكلة من السيرفر. جرّب تاني.';

/// The message a person should see for a failed API call.
///
/// The backend carries its own English text, so that text is shown as it comes: a validation
/// failure, a 401 and a 500 must not look the same. The code-mapped Arabic messages above take
/// priority, and [genericServerError] is used only when the response said nothing at all.
String serverErrorMessage({
  Map<dynamic, dynamic>? data,
  int? statusCode,
  bool connectionError = false,
  bool timeout = false,
}) {
  final code = data?['code'];
  if (code is String) {
    final known = arabicByCode[code];
    if (known != null) return known;
  }
  final message = _text(data?['message']);
  if (message != null) return message;
  final fieldError = _firstFieldError(data?['errors']);
  if (fieldError != null) return fieldError;
  final detail = _text(data?['detail']);
  if (detail != null) return detail;
  final title = _text(data?['title']);
  if (title != null) return title;
  if (connectionError) return 'مفيش اتصال بالإنترنت. اتأكد من الشبكة وجرّب تاني.';
  if (timeout) return 'السيرفر مش بيرد. جرّب تاني بعد شوية.';
  if (statusCode == 401) return 'الجلسة انتهت. سجّل دخول تاني.';
  if (statusCode == 403) return 'مش مسموحلك تعمل العملية دي.';
  // The server answered but said nothing useful: this is the one case for the generic line.
  if (statusCode != null) return genericServerError;
  return 'مشكلة في الاتصال بالسيرفر.';
}

String? _text(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// A validation response carries per-field errors; the first one is the one worth showing.
String? _firstFieldError(Object? errors) {
  if (errors is Map) {
    for (final value in errors.values) {
      final found = _firstFieldError(value);
      if (found != null) return found;
    }
    return null;
  }
  if (errors is List) {
    for (final value in errors) {
      final found = _firstFieldError(value);
      if (found != null) return found;
    }
    return null;
  }
  return _text(errors);
}
