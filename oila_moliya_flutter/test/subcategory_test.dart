import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:oila_moliya/data/budget_math.dart';
import 'package:oila_moliya/data/database.dart';

import 'database_test.dart' show openTestDb;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late Account cash;
  late String uzs;
  setUp(() async {
    db = openTestDb();
    cash = (await db.watchAccountBalances().first).single.account;
    uzs = cash.currencyId;
  });
  tearDown(() => db.close());

  Future<String> category(String name, {String? parentId, EntryType? kind}) =>
      db.saveCategory(
        name: name,
        kind: kind ?? EntryType.expense,
        icon: 'other',
        color: 0xFF000000,
        parentId: parentId,
      );

  Future<void> spend(String categoryId, int amount) => db.saveEntry(
    type: EntryType.expense,
    amount: amount,
    accountId: cash.id,
    categoryId: categoryId,
    date: DateTime(2027, 1, 5),
  );

  test(
    'a subcategory keeps its main category through saving and sync',
    () async {
      final tutors = await category('Repetitor');
      final maths = await category('Matematika', parentId: tutors);
      final cats = await db.watchCategories().first;
      final saved = cats.firstWhere((c) => c.id == maths);
      expect(saved.parentId, tutors);

      // What goes to the server carries the parent, and comes back with it.
      final json = saved.toJson();
      expect(json['parentId'], tutors);
      expect(Category.fromJson(json).parentId, tutors);

      // A record from an app before subcategories reads as a main category.
      final old = Map<String, dynamic>.of(json)..remove('parentId');
      expect(Category.fromJson(old).parentId, isNull);

      // Changing it to a main category again.
      await db.saveCategory(
        id: maths,
        name: 'Matematika',
        kind: EntryType.expense,
        icon: 'other',
        color: 0xFF000000,
      );
      final after = await db.watchCategories().first;
      expect(after.firstWhere((c) => c.id == maths).parentId, isNull);
    },
  );

  test('only one level: a subcategory of a subcategory, one of another kind '
      'or one whose main category is gone counts as a main category', () async {
    final tutors = await category('Repetitor');
    final maths = await category('Matematika', parentId: tutors);
    final deeper = await category('Algebra', parentId: maths);
    final salary = await category('Ish haqi 2', kind: EntryType.income);
    final wrongKind = await category('Aralash', parentId: salary);
    final orphan = await category('Yetim', parentId: 'no-such-category');
    final gone = await category('Eski');
    final underGone = await category('Eski ichida', parentId: gone);
    await db.deleteCategory(gone);

    final parents = subcategoryParents(await db.watchCategories().first);
    expect(parents[maths], tutors);
    expect(parents.containsKey(deeper), isFalse);
    expect(parents.containsKey(wrongKind), isFalse);
    expect(parents.containsKey(orphan), isFalse);
    expect(parents.containsKey(underGone), isFalse);
  });

  test('the main category\'s bar counts its subcategories, which get no bar '
      'of their own', () async {
    final tutors = await category('Repetitor');
    final maths = await category('Matematika', parentId: tutors);
    final english = await category('Ingliz tili', parentId: tutors);
    await db.saveBudget(
      categoryId: tutors,
      month: '2027-01',
      amount: 1500000,
      currencyId: uzs,
    );
    await spend(maths, 600000);
    await spend(english, 500000);
    await spend(tutors, 100000);

    final spent = await db.spentOnPhone(
      DateTime(2027, 1),
      DateTime(2027, 2),
    );
    final lines = budgetLines(
      categories: await db.watchCategories().first,
      budgets: await db.watchBudgets().first,
      spent: spent,
      month: '2027-01',
      mainCurrencyId: uzs,
    );
    final line = lines.singleWhere((l) => l.category.id == tutors);
    expect(line.spent, 1200000);
    expect(line.left, 300000);
    expect(lines.where((l) => l.category.id == maths), isEmpty);
    expect(lines.where((l) => l.category.id == english), isEmpty);

    // The same from the server's totals (by category id) rolled up.
    final rolled = rollUpSubcategories({
      maths: {uzs: 600000},
      english: {uzs: 500000},
      tutors: {uzs: 100000},
    }, await db.watchCategories().first);
    expect(rolled.keys, [tutors]);
    expect(rolled[tutors]![uzs], 1200000);
  });
}
