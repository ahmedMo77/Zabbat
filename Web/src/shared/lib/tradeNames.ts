/**
 * أسماء المهن بالعربي للعرض في لوحة الإدارة.
 *
 * الباك اند بيخزّن أسماء المهن بالإنجليزي (Electrical, Plumbing, Carpentry,
 * Air conditioning) وده مقصود، فبنترجمها وقت العرض بس. مفيش أي تغيير في الباك
 * اند ولا في البيانات المحفوظة.
 *
 * الربط الأول بالـ iconKey لأنه ثابت ومش بيتغير لما الاسم يتغير، وبعده بالاسم
 * الإنجليزي (لو الـ iconKey ناقص أو مختلف)، وأي مهنة الأدمن بيضيفها بنفسه
 * بتظهر باسمها زي ما هو — عمرها ما تطلع فاضية.
 *
 * نفس كلمات تطبيق الموبايل: كهربا، سباكة، نجارة، تكييف.
 */

const BY_ICON_KEY: Record<string, string> = {
  bolt: 'كهربا',
  water: 'سباكة',
  carpenter: 'نجارة',
  ac: 'تكييف',
}

const BY_ENGLISH_NAME: Record<string, string> = {
  electrical: 'كهربا',
  electric: 'كهربا',
  electricity: 'كهربا',
  plumbing: 'سباكة',
  plumber: 'سباكة',
  carpentry: 'نجارة',
  carpenter: 'نجارة',
  'air conditioning': 'تكييف',
  'air conditioner': 'تكييف',
  'air conditioning and refrigeration': 'تكييف',
  ac: 'تكييف',
  hvac: 'تكييف',
}

const normalize = (v: string) => v.trim().toLowerCase().replace(/[_\-.]+/g, ' ').replace(/\s+/g, ' ')

/** الاسم اللي بيتعرض للأدمن: عربي لو المهنة معروفة، وإلا الاسم الخام زي ما هو. */
export function tradeLabel(name: string, iconKey?: string | null): string {
  const byIcon = iconKey ? BY_ICON_KEY[iconKey.trim().toLowerCase()] : undefined
  if (byIcon) return byIcon
  const raw = (name ?? '').trim()
  return BY_ENGLISH_NAME[normalize(raw)] ?? raw
}
