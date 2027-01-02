import 'package:flutter_test/flutter_test.dart';
import 'package:oila_moliya/data/database.dart';
import 'package:oila_moliya/sync/family_access.dart';
import 'package:oila_moliya_client/oila_moliya_client.dart';

FamilyMember member(
  String preset, {
  required String user,
  bool seesAll = false,
  String shared = 'none',
  bool canAdd = true,
}) => FamilyMember(
  id: 1,
  familyId: 1,
  userId: UuidValue.fromString(user),
  displayName: preset,
  preset: preset,
  seesAllAccounts: seesAll,
  sharedAccountsLevel: shared,
  canAddEntries: canAdd,
  canEditOthers: false,
  canManageSetup: false,
  canManageMembers: false,
  canManageBudgets: false,
  canSeeFullReport: false,
);

Account account(String id, {String? owner}) => Account(
  id: id,
  name: id,
  type: 'cash',
  currencyId: 'uzs',
  ownerUserId: owner,
  openingBalance: 0,
  archived: false,
  sortOrder: 0,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  deleted: false,
  dirty: false,
);

void main() {
  const tom = '00000000-0000-4000-8000-000000000001';
  const kid = '00000000-0000-4000-8000-000000000002';
  final shared = account('shared');
  final tomsOwn = account('toms', owner: tom);
  final kidsOwn = account('kids', owner: kid);

  test('the phone works out access the same way the server checks it', () {
    final child = member('child', user: kid);
    expect(FamilyAccess.levelOf(child, shared, {}), Level.none);
    expect(FamilyAccess.levelOf(child, kidsOwn, {}), Level.add);
    expect(FamilyAccess.levelOf(child, tomsOwn, {}), Level.none);
    expect(
      FamilyAccess.levelOf(child, shared, {'shared': Level.view}),
      Level.view,
    );

    final m = member('member', user: kid, shared: 'add');
    expect(FamilyAccess.levelOf(m, shared, {}), Level.add);
    expect(FamilyAccess.levelOf(m, tomsOwn, {}), Level.none);

    final admin = member('admin', user: kid, seesAll: true, shared: 'add');
    expect(FamilyAccess.levelOf(admin, tomsOwn, {}), Level.add);

    final noAdding = member('custom', user: kid, shared: 'add', canAdd: false);
    expect(FamilyAccess.levelOf(noAdding, shared, {}), Level.view);
  });

  test('with no family, everything is allowed', () {
    final access = FamilyAccess(null);
    expect(access.canManageSetup, isTrue);
    expect(access.canAddTo(tomsOwn), isTrue);
  });

  test('a member who linked Telegram gets reminders there, not on the '
      'phone', () {
    FamilyState state({bool? linked}) => FamilyState(
      familyId: 1,
      name: 'Karimovlar',
      ownerUserId: UuidValue.fromString(tom),
      me: member('owner', user: tom),
      members: [member('owner', user: tom)],
      access: [],
      telegramLinked: linked,
    );
    expect(FamilyAccess(state(linked: true)).remindersInTelegram, isTrue);
    expect(FamilyAccess(state(linked: false)).remindersInTelegram, isFalse);
    // A server before stage 4 says nothing: the phone keeps reminding.
    expect(FamilyAccess(state()).remindersInTelegram, isFalse);
    expect(FamilyAccess(null).remindersInTelegram, isFalse);
  });
}
