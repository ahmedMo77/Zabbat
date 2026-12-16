/// Trade names for display.
///
/// The backend sends them in English (Electrical, Plumbing, ...) so they stay stable for the API,
/// so we translate them in the UI only. The first key is iconKey, then the English name,
/// and any trade the admin adds himself shows under its own name (it does not disappear).
const _byIconKey = <String, String>{
  'bolt': 'كهربا',
  'water': 'سباكة',
  'carpenter': 'نجارة',
  'ac': 'تكييف',
};

const _byName = <String, String>{
  'electrical': 'كهربا',
  'electric': 'كهربا',
  'electricity': 'كهربا',
  'plumbing': 'سباكة',
  'plumber': 'سباكة',
  'carpentry': 'نجارة',
  'carpenter': 'نجارة',
  'air conditioning': 'تكييف',
  'air conditioner': 'تكييف',
  'airconditioning': 'تكييف',
  'air conditioning repair': 'تكييف',
};

/// The trade name shown to the user.
String arabicTradeName(String name, {String? iconKey}) {
  final key = iconKey?.trim().toLowerCase();
  if (key != null && key.isNotEmpty) {
    final hit = _byIconKey[key];
    if (hit != null) return hit;
  }
  final raw = name.trim().toLowerCase();
  final byName = _byName[raw];
  if (byName != null) return byName;
  return name;
}
