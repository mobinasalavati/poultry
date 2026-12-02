import '../../sales/domain/sale_models.dart' show saleIncomeCategory;

/// Quick-pick suggestions for the finance entry form's category/item fields.
/// Free text always remains possible — these only seed an autocomplete list
/// so a farmer doesn't have to retype the same handful of recurring entries.
///
/// Expense categories are grouped (map key = the stored `category` value,
/// e.g. 'خوراک دام'); picking one narrows the `item` (title/description)
/// suggestions to that group's specific things (e.g. 'ذرت', 'سویا'). Income
/// has no natural grouping, so it gets one flat category suggestion list and
/// no item suggestions.
const expenseCategoryGroups = <String, List<String>>{
  'خوراک دام': [
    'ذرت',
    'کنجاله سویا',
    'روغن',
    'کنسانتره',
    'کربنات کلسیم',
    'فسفات',
    'جوش شیرین',
    'نمک',
  ],
  'دارو و درمان دام': ['داروی اسهال خونی (کوکسیدیوز)', 'واکسن', 'ویتامین و مکمل'],
  'دستمزد و رفاه کارگر': [
    'دستمزد کارگر',
    'غذا و آذوقه کارگر',
    'دارو و وسایل کارگر',
    'شارژ کارگر',
  ],
  'حمل و نقل و سوخت': [
    'بنزین',
    'کرایه حمل بار',
    'کرایه ایاب و ذهاب',
    'کارواش',
    'کپسول گاز',
  ],
  'تعمیر و نگهداری تجهیزات': [
    'تعمیر موتور برق',
    'تعویض روغن',
    'گریس و قطعات یدکی',
    'باتری',
  ],
  'اجاره و مجوز': ['اجاره مرغداری', 'مجوز جوجه‌ریزی'],
  'ملزومات': [
    'بستر (کاه/خاک اره)',
    'تجهیزات و ابزار',
    'آب مصرفی',
    'سایر ملزومات',
  ],
};

const incomeCategorySuggestions = <String>[
  saleIncomeCategory,
  'فروش کود',
  'سایر درآمد',
];

/// The item suggestions for expense group [category], or an empty list when
/// [category] isn't one of [expenseCategoryGroups]'s keys (e.g. free text).
List<String> expenseItemSuggestionsFor(String category) =>
    expenseCategoryGroups[category] ?? const [];

/// Reverse lookup for imports: the expense category whose item list
/// contains an exact (trimmed) match for [item], or null when nothing
/// matches — e.g. free text the farmer typed that was never one of these
/// suggestions. Never applied to income, which has no item groups.
String? matchExpenseCategoryForItem(String item) {
  final trimmed = item.trim();
  if (trimmed.isEmpty) return null;
  for (final entry in expenseCategoryGroups.entries) {
    if (entry.value.contains(trimmed)) return entry.key;
  }
  return null;
}
