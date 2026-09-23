import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/finance/domain/finance_category_suggestions.dart';

void main() {
  test('matches a known item to its category group', () {
    expect(matchExpenseCategoryForItem('ذرت'), 'خوراک دام');
  });

  test('matches an item after trimming surrounding whitespace', () {
    expect(matchExpenseCategoryForItem('  کنجاله سویا  '), 'خوراک دام');
  });

  test('matches an item from a different category group', () {
    expect(matchExpenseCategoryForItem('واکسن'), 'دارو و درمان دام');
  });

  test('matches an item from a newly added category group', () {
    expect(matchExpenseCategoryForItem('بنزین'), 'حمل و نقل و سوخت');
  });

  test('returns null for an item that matches nothing', () {
    expect(matchExpenseCategoryForItem('چیز عجیب'), isNull);
  });

  test('returns null for an empty or blank item', () {
    expect(matchExpenseCategoryForItem('   '), isNull);
  });
}
