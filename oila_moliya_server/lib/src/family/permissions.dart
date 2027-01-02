import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';

/// What a member may do with one account.
enum Level {
  none,
  view,
  add;

  static Level parse(String? s) =>
      Level.values.firstWhere((l) => l.name == s, orElse: () => Level.none);

  bool atLeast(Level other) => index >= other.index;
}

/// The presets a member can be given. Each fills every switch; the owner can
/// then change single switches, which makes the member "custom".
const presetNames = ['admin', 'member', 'child'];

/// Fills [m]'s switches from [preset] and returns it.
FamilyMember applyPreset(FamilyMember m, String preset) {
  switch (preset) {
    case 'owner':
    case 'admin':
      return m.copyWith(
        preset: preset,
        seesAllAccounts: true,
        sharedAccountsLevel: Level.add.name,
        canAddEntries: true,
        canEditOthers: true,
        canManageSetup: true,
        canManageMembers: true,
        canManageBudgets: true,
        canSeeFullReport: true,
      );
    case 'member':
      return m.copyWith(
        preset: preset,
        seesAllAccounts: false,
        sharedAccountsLevel: Level.add.name,
        canAddEntries: true,
        canEditOthers: false,
        canManageSetup: false,
        canManageMembers: false,
        canManageBudgets: false,
        canSeeFullReport: true,
      );
    case 'child':
      return m.copyWith(
        preset: preset,
        seesAllAccounts: false,
        sharedAccountsLevel: Level.none.name,
        canAddEntries: true,
        canEditOthers: false,
        canManageSetup: false,
        canManageMembers: false,
        canManageBudgets: false,
        canSeeFullReport: false,
      );
  }
  throw ArgumentError('unknown preset $preset');
}

/// The preset someone gets when they join with the invite code.
const joinPreset = 'child';

/// A new member with every switch off; [applyPreset] fills them.
FamilyMember blankMember({
  required int familyId,
  required UuidValue userId,
  required String displayName,
}) => FamilyMember(
  familyId: familyId,
  userId: userId,
  displayName: displayName,
  preset: 'custom',
  seesAllAccounts: false,
  sharedAccountsLevel: Level.none.name,
  canAddEntries: false,
  canEditOthers: false,
  canManageSetup: false,
  canManageMembers: false,
  canManageBudgets: false,
  canSeeFullReport: false,
);

bool isOwner(FamilyMember m) => m.preset == 'owner';

/// What [m] may do with the account [accountId], whose personal owner is
/// [accountOwner] (empty or null when shared). [overrides] are the levels the
/// owner set by hand for [m], by account id.
Level accountLevel(
  FamilyMember m, {
  required String accountId,
  required String? accountOwner,
  required Map<String, Level> overrides,
}) {
  Level level;
  if (isOwner(m) || m.seesAllAccounts) {
    level = Level.add;
  } else if (overrides.containsKey(accountId)) {
    level = overrides[accountId]!;
  } else if (accountOwner == m.userId.toString()) {
    level = Level.add;
  } else if (accountOwner == null || accountOwner.isEmpty) {
    level = Level.parse(m.sharedAccountsLevel);
  } else {
    level = Level.none;
  }
  if (level == Level.add && !m.canAddEntries) level = Level.view;
  return level;
}

/// Kinds of record the phones sync.
const kindCurrency = 'currency';
const kindAccount = 'account';
const kindCategory = 'category';
const kindBudget = 'budget';
const kindGoal = 'goal';
const kindRate = 'rate';
const kindDebt = 'debt';
const kindRecurring = 'recurring';
const kindEntry = 'entry';

/// One item on the family's shopping list (bozorlik roʻyxati). Everyone in
/// the family may add, tick, change and remove items.
const kindShopping = 'shopping_item';

/// The longest text one shopping list item may have.
const shoppingNameMax = 200;

/// The Smart list's other records, which everyone in the family may change
/// too: a product the family keeps (their own, or a favourite), a saved
/// list (template), and a finished trip with what was bought.
const kindShopProduct = 'shopping_product';
const kindShopTemplate = 'shopping_template';
const kindShopTrip = 'shopping_trip';

/// The expense category a shopping group's items go to (id is the group).
const kindShopGroup = 'shopping_group';

/// Every shopping kind.
const shoppingKinds = [
  kindShopping,
  kindShopProduct,
  kindShopTemplate,
  kindShopTrip,
  kindShopGroup,
];

/// Units a shopping list quantity may be in.
const shoppingUnits = ['kg', 'g', 'l', 'dona', 'bog', 'quti'];

/// The most items a template or a trip keeps.
const shopLinesMax = 300;

/// Entry types that move money for a debt: lending or paying back what was
/// borrowed takes money out, borrowing or being paid back puts it in.
const debtEntryTypes = ['debtOut', 'debtIn'];

/// In the order they are saved, so a record arrives after the ones it uses.
const syncKinds = [
  kindCurrency,
  kindAccount,
  kindCategory,
  kindRate,
  kindBudget,
  kindGoal,
  kindDebt,
  kindRecurring,
  kindEntry,
  kindShopping,
  kindShopProduct,
  kindShopTemplate,
  kindShopTrip,
  kindShopGroup,
];

/// Currencies (with their monthly rates), accounts and categories are the
/// family's setup.
bool isSetupKind(String kind) =>
    kind == kindCurrency ||
    kind == kindRate ||
    kind == kindAccount ||
    kind == kindCategory;

/// Monthly limits and savings goals, changed by those who manage budgets.
bool isBudgetKind(String kind) => kind == kindBudget || kind == kindGoal;

/// How often a repeating payment comes due.
const recurringFrequencies = ['weekly', 'monthly', 'yearly'];

/// Entry types a repeating payment can make.
const recurringEntryTypes = ['expense', 'income', 'transfer'];

/// Everyone keeps their own debts; the owner and those who see every
/// account (Admins) see the whole family's.
bool seesAllDebts(FamilyMember m) => isOwner(m) || m.seesAllAccounts;
