import 'dart:convert';

import 'package:oila_moliya_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

/// The permission checks for each preset, run before real family money goes
/// in: what each member may see, add and change, and how sync settles two
/// changes of one record.
void main() {
  withServerpod(
    'Given a family with an owner, a child, a member and an admin',
    (
      sessionBuilder,
      endpoints,
    ) {
      final ownerId = const Uuid().v4obj();
      final childId = const Uuid().v4obj();
      final memberId = const Uuid().v4obj();
      final adminId = const Uuid().v4obj();
      final strangerId = const Uuid().v4obj();

      TestSessionBuilder as(UuidValue id) => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          id.toString(),
          {},
        ),
      );

      final t0 = DateTime.utc(2026, 12, 24, 10);

      SyncChange rec(
        String kind,
        Map<String, dynamic> data, {
        DateTime? at,
        bool deleted = false,
      }) => SyncChange(
        kind: kind,
        recordId: data['id'] as String,
        data: jsonEncode(data),
        deleted: deleted,
        updatedAt: at ?? t0,
      );

      Map<String, dynamic> account(String id, {String? owner}) => {
        'id': id,
        'name': id,
        'type': 'cash',
        'currencyId': 'uzs',
        'openingBalance': 0,
        'ownerUserId': owner,
      };

      Map<String, dynamic> entry(
        String id,
        String accountId, {
        int amount = 1000,
        String? to,
      }) => {
        'id': id,
        'type': to == null ? 'expense' : 'transfer',
        'amount': amount,
        'currencyId': 'uzs',
        'accountId': accountId,
        'categoryId': to == null ? 'food' : null,
        'toAccountId': to,
        'toAmount': to == null ? null : amount,
        'note': '',
      };

      /// Everything [id] may see now, fetched from scratch.
      Future<Map<String, SyncChange>> seen(UuidValue id) async {
        var r = await endpoints.sync.pull(as(id), 0, 0);
        final version = r.state.me.permissionsVersion;
        final all = <String, SyncChange>{};
        var since = 0;
        do {
          r = await endpoints.sync.pull(as(id), since, version);
          expect(r.resetRequired, isFalse);
          for (final c in r.records) {
            all[c.recordId] = c;
          }
          since = r.nextSince;
        } while (r.hasMore);
        return all;
      }

      late FamilyState ownerState;

      setUp(() async {
        ownerState = await endpoints.family.create(
          as(ownerId),
          'Bizning oila',
          'Tom',
          'uzs',
        );
        final pushed = await endpoints.sync.push(as(ownerId), [
          rec('entry', entry('e-shared', 'acc-shared')),
          rec('entry', entry('e-personal', 'acc-owner')),
          rec('currency', {
            'id': 'uzs',
            'code': 'UZS',
            'name': 'soʻm',
            'symbol': 'soʻm',
            'decimals': 0,
          }),
          rec('account', account('acc-shared')),
          rec('account', account('acc-owner', owner: ownerId.toString())),
          rec('category', {
            'id': 'food',
            'name': 'Oziq-ovqat',
            'kind': 'expense',
          }),
        ]);
        expect(pushed.rejected, isEmpty);
        final code = ownerState.inviteCode!;
        await endpoints.family.join(as(childId), code.toLowerCase(), 'Muslima');
        final m = await endpoints.family.join(as(memberId), code, 'Soliha');
        final a = await endpoints.family.join(as(adminId), code, 'Zilola');
        await endpoints.family.updateMember(
          as(ownerId),
          m.me.copyWith(preset: 'member'),
        );
        await endpoints.family.updateMember(
          as(ownerId),
          a.me.copyWith(preset: 'admin'),
        );
      });

      test('the owner sees everything they sent', () async {
        final s = await seen(ownerId);
        expect(
          s.keys,
          containsAll(['uzs', 'food', 'acc-shared', 'acc-owner', 'e-shared']),
        );
        expect(s['e-shared']!.createdBy, ownerId.toString());
      });

      test('someone who joins with the code starts as a child and sees '
          'no accounts or entries', () async {
        final mine = await endpoints.family.mine(as(childId));
        expect(mine!.me.preset, 'child');
        expect(mine.inviteCode, isNull);
        final s = await seen(childId);
        expect(s.keys, containsAll(['uzs', 'food']));
        expect(s.keys, isNot(contains('acc-shared')));
        expect(s.keys, isNot(contains('e-shared')));
        final r = await endpoints.sync.push(as(childId), [
          rec('entry', entry('e-child', 'acc-shared')),
        ]);
        expect(r.rejected, ['e-child']);
      });

      test('a child given one account sees and adds only there', () async {
        final child = (await endpoints.family.mine(as(childId)))!.me;
        await endpoints.family.setAccountAccess(
          as(ownerId),
          child.id!,
          'acc-shared',
          'add',
        );
        // Their old permissions version is now stale, so the phone resets.
        final stale = await endpoints.sync.pull(
          as(childId),
          0,
          child.permissionsVersion,
        );
        expect(stale.resetRequired, isTrue);

        final s = await seen(childId);
        expect(s.keys, containsAll(['acc-shared', 'e-shared']));
        expect(s.keys, isNot(contains('acc-owner')));
        expect(s.keys, isNot(contains('e-personal')));

        final added = await endpoints.sync.push(as(childId), [
          rec('entry', entry('e-child', 'acc-shared')),
          rec('entry', entry('e-child-2', 'acc-owner')),
        ]);
        expect(added.accepted, ['e-child']);
        expect(added.rejected, ['e-child-2']);

        // Not their own entry: refused.
        final edit = await endpoints.sync.push(as(childId), [
          rec(
            'entry',
            entry('e-shared', 'acc-shared', amount: 5),
            at: t0.add(const Duration(hours: 1)),
          ),
        ]);
        expect(edit.rejected, ['e-shared']);

        final ownerSees = await seen(ownerId);
        expect(ownerSees['e-child']!.createdBy, childId.toString());
      });

      test('a member sees shared and own accounts, adds there, and changes '
          'only their own entries', () async {
        final s = await seen(memberId);
        expect(s.keys, containsAll(['acc-shared', 'e-shared']));
        expect(s.keys, isNot(contains('acc-owner')));

        final r = await endpoints.sync.push(as(memberId), [
          rec('account', account('acc-member', owner: memberId.toString())),
          rec('entry', entry('e-member', 'acc-shared')),
          rec(
            'entry',
            entry('e-shared', 'acc-shared', amount: 5),
            at: t0.add(const Duration(hours: 1)),
          ),
        ]);
        // Accounts are setup, which members don't manage.
        expect(r.accepted, ['e-member']);
        expect(r.rejected, containsAll(['acc-member', 'e-shared']));

        final later = await endpoints.sync.push(as(memberId), [
          rec(
            'entry',
            entry('e-member', 'acc-shared', amount: 2500),
            at: t0.add(const Duration(hours: 2)),
          ),
        ]);
        expect(later.accepted, ['e-member']);
      });

      test('an admin sees personal accounts, changes anyone\'s entries and '
          'manages setup', () async {
        final s = await seen(adminId);
        expect(s.keys, containsAll(['acc-owner', 'e-personal']));
        final r = await endpoints.sync.push(as(adminId), [
          rec('category', {'id': 'bozor', 'name': 'Bozor', 'kind': 'expense'}),
          rec(
            'entry',
            entry('e-personal', 'acc-owner', amount: 7000),
            at: t0.add(const Duration(hours: 1)),
          ),
        ]);
        expect(r.rejected, isEmpty);
        final changed = (await seen(ownerId))['e-personal']!;
        expect(jsonDecode(changed.data)['amount'], 7000);
        // Who made it does not change when someone else edits it.
        expect(changed.createdBy, ownerId.toString());
      });

      test(
        'an account made personal disappears for members who saw it',
        () async {
          expect((await seen(memberId)).keys, contains('acc-shared'));
          await endpoints.sync.push(as(ownerId), [
            rec(
              'account',
              account('acc-shared', owner: ownerId.toString()),
              at: t0.add(const Duration(hours: 1)),
            ),
          ]);
          final s = await seen(memberId);
          expect(s.keys, isNot(contains('acc-shared')));
          expect(s.keys, isNot(contains('e-shared')));
        },
      );

      test(
        'when two phones change one record, the later change wins',
        () async {
          await endpoints.sync.push(as(adminId), [
            rec(
              'entry',
              entry('e-shared', 'acc-shared', amount: 9000),
              at: t0.add(const Duration(hours: 3)),
            ),
          ]);
          final before = (await seen(ownerId))['e-shared']!;
          final r = await endpoints.sync.push(as(ownerId), [
            rec(
              'entry',
              entry('e-shared', 'acc-shared', amount: 1),
              at: t0.add(const Duration(hours: 2)),
            ),
          ]);
          expect(r.accepted, ['e-shared']);
          final after = (await seen(ownerId))['e-shared']!;
          expect(jsonDecode(after.data)['amount'], 9000);
          expect(after.updatedAt, before.updatedAt);
        },
      );

      test('only managers change members, and nobody else\'s family is '
          'reachable', () async {
        final child = (await endpoints.family.mine(as(childId)))!.me;
        await expectLater(
          endpoints.family.updateMember(
            as(memberId),
            child.copyWith(preset: 'admin'),
          ),
          throwsA(isA<FamilyException>()),
        );
        await expectLater(
          endpoints.family.join(as(strangerId), 'WRONG1', 'X'),
          throwsA(isA<FamilyException>()),
        );
        await expectLater(
          endpoints.sync.pull(as(strangerId), 0, 0),
          throwsA(isA<FamilyException>()),
        );
        final other = await endpoints.family.create(
          as(strangerId),
          'Boshqa oila',
          'X',
          null,
        );
        expect(other.familyId, isNot(ownerState.familyId));
        expect((await seen(strangerId)), isEmpty);
      });

      group('budgets and goals', () {
        final dec1 = DateTime(2026, 12).millisecondsSinceEpoch;
        final jan1 = DateTime(2027).millisecondsSinceEpoch;
        final dec10 = DateTime(2026, 12, 10).millisecondsSinceEpoch;
        final nov10 = DateTime(2026, 11, 10).millisecondsSinceEpoch;

        Map<String, dynamic> budget(String category, int amount) => {
          'id': '$category:2026-12',
          'categoryId': category,
          'month': '2026-12',
          'amount': amount,
          'currencyId': 'uzs',
        };

        Map<String, dynamic> goal(String id, String accountId) => {
          'id': id,
          'name': 'Mashina',
          'target': 50000000,
          'currencyId': 'uzs',
          'accountId': accountId,
        };

        test('only those who manage budgets set limits and goals, and '
            'everyone sees the limits', () async {
          final byChild = await endpoints.sync.push(as(childId), [
            rec('budget', budget('food', 1000000)),
          ]);
          expect(byChild.rejected, ['food:2026-12']);
          final byMember = await endpoints.sync.push(as(memberId), [
            rec('budget', budget('food', 1000000)),
            rec('goal', goal('g-shared', 'acc-shared')),
          ]);
          expect(byMember.rejected, ['food:2026-12', 'g-shared']);
          final byOwner = await endpoints.sync.push(as(ownerId), [
            rec('budget', budget('food', 3000000)),
            rec('goal', goal('g-shared', 'acc-shared')),
            rec('goal', goal('g-owner', 'acc-owner')),
          ]);
          expect(byOwner.rejected, isEmpty);
          final byAdmin = await endpoints.sync.push(as(adminId), [
            rec(
              'budget',
              budget('food', 2500000),
              at: t0.add(const Duration(hours: 1)),
            ),
          ]);
          expect(byAdmin.rejected, isEmpty);

          final child = await seen(childId);
          expect(jsonDecode(child['food:2026-12']!.data)['amount'], 2500000);
          // The goals' accounts are not opened for the child.
          expect(child.keys, isNot(contains('g-shared')));
          final member = await seen(memberId);
          expect(member.keys, contains('g-shared'));
          expect(member.keys, isNot(contains('g-owner')));
          expect((await seen(adminId)).keys, contains('g-owner'));
        });

        test('everyone gets the whole family\'s spending per category, '
            'personal accounts included', () async {
          final pushed = await endpoints.sync.push(as(ownerId), [
            rec('entry', {
              ...entry('e-dec-a', 'acc-owner', amount: 40000),
              'date': dec10,
            }),
            rec('entry', {
              ...entry('e-dec-b', 'acc-shared', amount: 15000),
              'date': dec10,
            }),
            rec('entry', {
              ...entry('e-dec-gone', 'acc-shared', amount: 99999),
              'date': dec10,
            }, deleted: true),
            rec('entry', {
              ...entry('e-nov', 'acc-shared', amount: 7000),
              'date': nov10,
            }),
            rec('entry', {
              ...entry('e-move', 'acc-shared', amount: 5000, to: 'acc-owner'),
              'date': dec10,
            }),
            rec('entry', {
              ...entry('e-pay', 'acc-shared', amount: 300000),
              'type': 'income',
              'date': dec10,
            }),
          ]);
          expect(pushed.rejected, isEmpty);
          // The child sees no account at all, yet gets the totals.
          final totals = await endpoints.budget.spent(as(childId), dec1, jan1);
          expect(totals, hasLength(1));
          expect(totals.single.categoryId, 'food');
          expect(totals.single.currencyId, 'uzs');
          expect(totals.single.amount, 55000);
          await expectLater(
            endpoints.budget.spent(as(strangerId), dec1, jan1),
            throwsA(isA<FamilyException>()),
          );
        });
      });

      group('rates and reports', () {
        final nov1 = DateTime(2026, 11).millisecondsSinceEpoch;
        final dec1 = DateTime(2026, 12).millisecondsSinceEpoch;
        final jan1 = DateTime(2027).millisecondsSinceEpoch;
        final dec10 = DateTime(2026, 12, 10).millisecondsSinceEpoch;
        final nov10 = DateTime(2026, 11, 10).millisecondsSinceEpoch;

        Map<String, dynamic> rate(String month, String value) => {
          'id': 'usd:$month',
          'currencyId': 'usd',
          'month': month,
          'rate': value,
        };

        test('only those who manage setup type rates, and everyone gets '
            'them', () async {
          final byChild = await endpoints.sync.push(as(childId), [
            rec('rate', rate('2026-12', '12800')),
          ]);
          expect(byChild.rejected, ['usd:2026-12']);
          final byMember = await endpoints.sync.push(as(memberId), [
            rec('rate', rate('2026-12', '12800')),
          ]);
          expect(byMember.rejected, ['usd:2026-12']);
          final bad = await endpoints.sync.push(as(ownerId), [
            rec('rate', rate('2026-11', 'oʻn ikki ming')),
          ]);
          expect(bad.rejected, ['usd:2026-11']);
          final byAdmin = await endpoints.sync.push(as(adminId), [
            rec('rate', rate('2026-12', '12850.5')),
          ]);
          expect(byAdmin.rejected, isEmpty);
          final child = await seen(childId);
          expect(jsonDecode(child['usd:2026-12']!.data)['rate'], '12850.5');
        });

        test('the full report has the whole family\'s income and spending '
            'per month, category, currency and member', () async {
          final pushed = await endpoints.sync.push(as(ownerId), [
            rec('account', {
              ...account('acc-usd', owner: ownerId.toString()),
              'currencyId': 'usd',
            }),
            rec('entry', {
              ...entry('r-dec-a', 'acc-owner', amount: 40000),
              'date': dec10,
            }),
            rec('entry', {
              ...entry('r-dec-usd', 'acc-usd', amount: 2500),
              'currencyId': 'usd',
              'date': dec10,
            }),
            rec('entry', {
              ...entry('r-dec-pay', 'acc-shared', amount: 300000),
              'type': 'income',
              'categoryId': 'salary',
              'date': dec10,
            }),
            rec('entry', {
              ...entry('r-move', 'acc-shared', amount: 5000, to: 'acc-owner'),
              'date': dec10,
            }),
            rec('entry', {
              ...entry('r-gone', 'acc-shared', amount: 99999),
              'date': dec10,
            }, deleted: true),
            rec('entry', {
              ...entry('r-nov', 'acc-shared', amount: 7000),
              'date': nov10,
            }),
          ]);
          expect(pushed.rejected, isEmpty);
          final byMember = await endpoints.sync.push(as(memberId), [
            rec('entry', {
              ...entry('r-dec-m', 'acc-shared', amount: 1000),
              'date': dec10,
            }),
          ]);
          expect(byMember.rejected, isEmpty);

          // A member cannot open the owner's accounts, yet gets the totals.
          final totals = await endpoints.report.totals(as(memberId), [
            nov1,
            dec1,
            jan1,
          ]);
          int sum(
            int month,
            String type, {
            String? currency,
            String? who,
          }) => totals
              .where(
                (t) =>
                    t.monthIndex == month &&
                    t.type == type &&
                    (currency == null || t.currencyId == currency) &&
                    (who == null || t.createdBy == who),
              )
              .fold(0, (a, t) => a + t.amount);
          expect(sum(0, 'expense'), 7000);
          expect(sum(1, 'expense', currency: 'uzs'), 41000);
          expect(sum(1, 'expense', currency: 'usd'), 2500);
          expect(sum(1, 'income'), 300000);
          expect(sum(1, 'expense', who: memberId.toString()), 1000);
          expect(totals.where((t) => t.type == 'transfer'), isEmpty);

          await expectLater(
            endpoints.report.totals(as(childId), [dec1, jan1]),
            throwsA(isA<FamilyException>()),
          );
          await expectLater(
            endpoints.report.totals(as(ownerId), [jan1, dec1]),
            throwsA(isA<FamilyException>()),
          );
        });
      });

      group('debts', () {
        Map<String, dynamic> debt(
          String id, {
          String direction = 'lent',
          int amount = 50000,
        }) => {
          'id': id,
          'direction': direction,
          'personName': 'Akmal',
          'amount': amount,
          'currencyId': 'uzs',
          'date': t0.millisecondsSinceEpoch,
          'dueDate': null,
          'note': '',
        };

        Map<String, dynamic> debtEntry(
          String id,
          String accountId,
          String debtId, {
          String type = 'debtOut',
          int amount = 50000,
        }) => {
          'id': id,
          'type': type,
          'amount': amount,
          'currencyId': 'uzs',
          'accountId': accountId,
          'categoryId': null,
          'toAccountId': null,
          'toAmount': null,
          'debtId': debtId,
          'date': t0.millisecondsSinceEpoch,
          'note': '',
        };

        Future<Map<String, SyncChange>> seenWithDebts(UuidValue id) async {
          var r = await endpoints.sync.pullWithDebts(as(id), 0, 0);
          final version = r.state.me.permissionsVersion;
          final all = <String, SyncChange>{};
          var since = 0;
          do {
            r = await endpoints.sync.pullWithDebts(as(id), since, version);
            expect(r.resetRequired, isFalse);
            for (final c in r.records) {
              all[c.recordId] = c;
            }
            since = r.nextSince;
          } while (r.hasMore);
          return all;
        }

        setUp(() async {
          final member = (await endpoints.family.mine(as(memberId)))!.me;
          expect(member.preset, 'member');
        });

        test('each person sees their own debts and the owner and admins '
            'see all, while older apps get none', () async {
          final own = await endpoints.sync.push(as(ownerId), [
            rec('debt', debt('d-owner')),
            rec('entry', debtEntry('de-owner', 'acc-shared', 'd-owner')),
          ]);
          expect(own.rejected, isEmpty);
          final member = await endpoints.sync.push(as(memberId), [
            rec('debt', debt('d-member', direction: 'borrowed')),
            rec(
              'entry',
              debtEntry('de-member', 'acc-shared', 'd-member', type: 'debtIn'),
            ),
          ]);
          expect(member.rejected, isEmpty);

          final memberSees = await seenWithDebts(memberId);
          expect(memberSees.keys, contains('d-member'));
          expect(memberSees.keys, isNot(contains('d-owner')));
          // The money moved on a shared account, so its balance needs both.
          expect(memberSees.keys, containsAll(['de-owner', 'de-member']));
          expect(memberSees['d-member']!.createdBy, memberId.toString());

          for (final id in [ownerId, adminId]) {
            final s = await seenWithDebts(id);
            expect(s.keys, containsAll(['d-owner', 'd-member']));
          }

          // The pull older apps use leaves debts and their entries out.
          final old = await seen(ownerId);
          expect(old.keys, contains('e-shared'));
          expect(
            old.keys,
            isNot(anyOf(contains('d-owner'), contains('de-owner'))),
          );
        });

        test('only the owner and admins change someone else\'s debt', () async {
          await endpoints.sync.push(as(memberId), [
            rec('debt', debt('d-member')),
          ]);
          final later = t0.add(const Duration(hours: 1));
          final child = await endpoints.sync.push(as(childId), [
            rec('debt', debt('d-member', amount: 1), at: later),
            rec('debt', debt('d-child')),
          ]);
          expect(child.rejected, ['d-member']);
          expect(child.accepted, ['d-child']);
          final admin = await endpoints.sync.push(as(adminId), [
            rec('debt', debt('d-member', amount: 40000), at: later),
          ]);
          expect(admin.accepted, ['d-member']);
          final s = await seenWithDebts(memberId);
          expect(jsonDecode(s['d-member']!.data)['amount'], 40000);
          expect(s['d-member']!.createdBy, memberId.toString());
        });

        test('debt money never counts as spending or income', () async {
          await endpoints.sync.push(as(ownerId), [
            rec('debt', debt('d-1')),
            rec('entry', debtEntry('de-1', 'acc-shared', 'd-1')),
          ]);
          final spent = await endpoints.budget.spent(
            as(ownerId),
            t0.subtract(const Duration(days: 40)).millisecondsSinceEpoch,
            t0.add(const Duration(days: 40)).millisecondsSinceEpoch,
          );
          expect(spent.fold(0, (a, r) => a + r.amount), 0);
        });

        test('a debt entry without its debt id is refused', () async {
          final bad = debtEntry('de-bad', 'acc-shared', 'x')..remove('debtId');
          final r = await endpoints.sync.push(as(ownerId), [
            rec('entry', bad),
          ]);
          expect(r.rejected, ['de-bad']);
        });
      });

      group('repeating payments', () {
        Map<String, dynamic> plan(
          String id,
          String accountId, {
          String frequency = 'monthly',
          int amount = 600000,
        }) => {
          'id': id,
          'type': 'expense',
          'frequency': frequency,
          'amount': amount,
          'currencyId': 'uzs',
          'accountId': accountId,
          'categoryId': 'food',
          'toAccountId': null,
          'toAmount': null,
          'startDate': t0.millisecondsSinceEpoch,
          'note': 'Repetitor',
        };

        test('whoever adds to an account sets one up there; those who see '
            'the account see it, others do not', () async {
          final r = await endpoints.sync.push(as(memberId), [
            rec('recurring', plan('r-member', 'acc-shared')),
          ]);
          expect(r.rejected, isEmpty);
          final owner = await endpoints.sync.push(as(ownerId), [
            rec('recurring', plan('r-owner', 'acc-owner')),
          ]);
          expect(owner.rejected, isEmpty);
          final child = await endpoints.sync.push(as(childId), [
            rec('recurring', plan('r-child', 'acc-shared')),
          ]);
          expect(child.rejected, ['r-child']);

          final ownerSees = await seen(ownerId);
          expect(ownerSees['r-member']!.createdBy, memberId.toString());
          expect(
            jsonDecode(ownerSees['r-member']!.data)['createdBy'],
            memberId.toString(),
          );
          final memberSees = await seen(memberId);
          expect(memberSees.keys, contains('r-member'));
          expect(memberSees.keys, isNot(contains('r-owner')));
          expect((await seen(childId)).keys, isNot(contains('r-member')));
        });

        test('only its maker, the owner and admins change it', () async {
          await endpoints.sync.push(as(memberId), [
            rec('recurring', plan('r-member', 'acc-shared')),
          ]);
          final later = t0.add(const Duration(hours: 1));
          final byAdmin = await endpoints.sync.push(as(adminId), [
            rec(
              'recurring',
              plan('r-member', 'acc-shared', amount: 1),
              at: later,
            ),
          ]);
          expect(byAdmin.rejected, isEmpty);
          await endpoints.sync.push(as(ownerId), [
            rec('recurring', plan('r-owner-shared', 'acc-shared')),
          ]);
          final byMember = await endpoints.sync.push(as(memberId), [
            rec(
              'recurring',
              plan('r-owner-shared', 'acc-shared', amount: 1),
              at: later,
            ),
          ]);
          expect(byMember.rejected, ['r-owner-shared']);
        });

        test('a payment added from it is an ordinary entry, and a wrong '
            'schedule is refused', () async {
          await endpoints.sync.push(as(memberId), [
            rec('recurring', plan('r-member', 'acc-shared')),
          ]);
          final due = {
            ...entry('r-member@2026-12-24', 'acc-shared', amount: 600000),
            'recurringId': 'r-member',
            'date': t0.millisecondsSinceEpoch,
          };
          final added = await endpoints.sync.push(as(ownerId), [
            rec('entry', due),
          ]);
          expect(added.rejected, isEmpty);
          final bad = await endpoints.sync.push(as(ownerId), [
            rec('recurring', plan('r-bad', 'acc-shared', frequency: 'daily')),
          ]);
          expect(bad.rejected, ['r-bad']);
          final spent = await endpoints.budget.spent(
            as(ownerId),
            t0.subtract(const Duration(days: 40)).millisecondsSinceEpoch,
            t0.add(const Duration(days: 40)).millisecondsSinceEpoch,
          );
          // The added payment counts; the repeating payment itself does not.
          expect(spent.fold(0, (a, r) => a + r.amount), 600000);
        });
      });

      group('shopping list', () {
        Map<String, dynamic> item(
          String id,
          String name, {
          bool checked = false,
        }) => {
          'id': id,
          'name': name,
          'checked': checked,
          'checkedBy': checked ? childId.toString() : '',
          'createdAt': t0.millisecondsSinceEpoch,
        };

        test('everyone, a child too, adds items, and everyone sees them '
            'with who added them', () async {
          final r = await endpoints.sync.push(as(childId), [
            rec('shopping_item', item('s-sut', 'Sut 2 l')),
          ]);
          expect(r.rejected, isEmpty);
          for (final id in [ownerId, memberId, adminId, childId]) {
            final s = await seen(id);
            expect(s['s-sut']!.createdBy, childId.toString());
            expect(jsonDecode(s['s-sut']!.data)['name'], 'Sut 2 l');
          }
        });

        test('anyone ticks, changes or removes an item someone else '
            'added', () async {
          await endpoints.sync.push(as(ownerId), [
            rec('shopping_item', item('s-non', 'Non 3')),
          ]);
          final later = t0.add(const Duration(minutes: 5));
          final ticked = await endpoints.sync.push(as(childId), [
            rec(
              'shopping_item',
              item('s-non', 'Non 3', checked: true),
              at: later,
            ),
          ]);
          expect(ticked.rejected, isEmpty);
          var s = await seen(memberId);
          expect(jsonDecode(s['s-non']!.data)['checked'], isTrue);
          // Who added it stays the owner.
          expect(s['s-non']!.createdBy, ownerId.toString());

          final removed = await endpoints.sync.push(as(memberId), [
            rec(
              'shopping_item',
              item('s-non', 'Non 3', checked: true),
              at: later.add(const Duration(minutes: 1)),
              deleted: true,
            ),
          ]);
          expect(removed.rejected, isEmpty);
          s = await seen(ownerId);
          expect(s['s-non']!.deleted, isTrue);
        });

        test('an item keeps its product, quantity and unit, and an app '
            'from before the Smart list does not wipe them', () async {
          await endpoints.sync.push(as(ownerId), [
            rec('shopping_item', {
              ...item('s-sabzi', 'Sariq sabzi'),
              'productId': 'sabzi',
              'quantity': 1.5,
              'unit': 'kg',
              'groupKey': 'sabzavot',
            }),
          ]);
          final later = t0.add(const Duration(minutes: 5));
          final r = await endpoints.sync.push(as(childId), [
            rec(
              'shopping_item',
              item('s-sabzi', 'Sariq sabzi', checked: true),
              at: later,
            ),
          ]);
          expect(r.rejected, isEmpty);
          final data = jsonDecode((await seen(memberId))['s-sabzi']!.data);
          expect(data['checked'], isTrue);
          expect(data['quantity'], 1.5);
          expect(data['unit'], 'kg');
          expect(data['productId'], 'sabzi');
        });

        test('a bad quantity or unit is refused', () async {
          final r = await endpoints.sync.push(as(ownerId), [
            rec('shopping_item', {
              ...item('s-neg', 'Sut'),
              'quantity': -1,
              'unit': 'l',
            }),
            rec('shopping_item', {
              ...item('s-unit', 'Sut'),
              'quantity': 1,
              'unit': 'tonna',
            }),
          ]);
          expect(r.rejected, containsAll(['s-neg', 's-unit']));
        });

        test('products, templates and trips are saved by anyone, a child '
            'too, and seen by everyone', () async {
          final lines = jsonEncode([
            {'name': 'Sut', 'productId': 'sut', 'quantity': 2, 'unit': 'l'},
            {'name': 'Non 3'},
          ]);
          final at = t0.millisecondsSinceEpoch;
          final r = await endpoints.sync.push(as(childId), [
            rec('shopping_product', {
              'id': 'o:qora sovun',
              'name': 'Qora sovun',
              'groupKey': 'uy',
              'unit': 'dona',
              'favorite': true,
              'createdAt': at,
            }),
            rec('shopping_template', {
              'id': 'tp1',
              'name': 'Haftalik bozor',
              'itemsJson': lines,
              'createdAt': at,
            }),
            rec('shopping_trip', {
              'id': 'tr1',
              'finishedAt': at,
              'entryId': 'e1',
              'itemsJson': lines,
              'createdAt': at,
            }),
          ]);
          expect(r.rejected, isEmpty);
          final s = await seen(memberId);
          expect(jsonDecode(s['o:qora sovun']!.data)['groupKey'], 'uy');
          expect(s['tp1']!.createdBy, childId.toString());
          expect(jsonDecode(s['tr1']!.data)['createdBy'], childId.toString());
        });

        test('a group\'s category and a trip\'s prices, store and total '
            'are kept', () async {
          final at = t0.millisecondsSinceEpoch;
          final r = await endpoints.sync.push(as(memberId), [
            rec('shopping_group', {
              'id': 'uy',
              'categoryId': 'c-other',
            }),
            rec('shopping_trip', {
              'id': 'tr2',
              'finishedAt': at,
              'entryIds': 'e1,e2',
              'store': 'Korzinka',
              'total': 39000,
              'itemsJson': jsonEncode([
                {'name': 'Sut', 'quantity': 2, 'unit': 'l', 'price': 24000},
                {
                  'name': 'Shokolad',
                  'price': 15000,
                  'unplanned': true,
                },
              ]),
              'createdAt': at,
            }),
          ]);
          expect(r.rejected, isEmpty);
          final s = await seen(childId);
          expect(jsonDecode(s['uy']!.data)['categoryId'], 'c-other');
          expect(jsonDecode(s['tr2']!.data)['total'], 39000);
        });

        test('a template or trip with bad items is refused', () async {
          final at = t0.millisecondsSinceEpoch;
          final r = await endpoints.sync.push(as(ownerId), [
            rec('shopping_template', {
              'id': 'tp-bad',
              'name': 'Yomon',
              'itemsJson': 'not json',
              'createdAt': at,
            }),
            rec('shopping_template', {
              'id': 'tp-noname',
              'name': 'Bosh',
              'itemsJson': jsonEncode([
                {'name': ''},
              ]),
              'createdAt': at,
            }),
            rec('shopping_trip', {
              'id': 'tr-many',
              'finishedAt': at,
              'itemsJson': jsonEncode([
                for (var i = 0; i < 301; i++) {'name': 'x$i'},
              ]),
              'createdAt': at,
            }),
            rec('shopping_trip', {
              'id': 'tr-neg',
              'finishedAt': at,
              'itemsJson': jsonEncode([
                {'name': 'Sut', 'price': -5},
              ]),
              'createdAt': at,
            }),
            rec('shopping_product', {
              'id': 'o:x',
              'name': 'X',
              'groupKey': 'uy',
              'unit': 'tonna',
              'favorite': false,
            }),
          ]);
          expect(
            r.rejected,
            containsAll(['tp-bad', 'tp-noname', 'tr-many', 'tr-neg', 'o:x']),
          );
        });

        test('an empty or too long item is refused', () async {
          final r = await endpoints.sync.push(as(ownerId), [
            rec('shopping_item', item('s-empty', '   ')),
            rec('shopping_item', item('s-long', 'x' * 201)),
            rec(
              'shopping_item',
              {...item('s-nocheck', 'Guruch')}..remove('checked'),
            ),
          ]);
          expect(r.rejected, containsAll(['s-empty', 's-long', 's-nocheck']));
        });

        test('items count toward no budget or report', () async {
          await endpoints.sync.push(as(ownerId), [
            rec('shopping_item', item('s-go', 'Guruch 5 kg')),
          ]);
          final spent = await endpoints.budget.spent(
            as(ownerId),
            t0.subtract(const Duration(days: 40)).millisecondsSinceEpoch,
            t0.add(const Duration(days: 40)).millisecondsSinceEpoch,
          );
          expect(spent, isEmpty);
        });
      });

      test('a removed member can no longer fetch anything', () async {
        final child = (await endpoints.family.mine(as(childId)))!.me;
        await endpoints.family.removeMember(as(ownerId), child.id!);
        expect(await endpoints.family.mine(as(childId)), isNull);
        await expectLater(
          endpoints.sync.pull(as(childId), 0, 0),
          throwsA(isA<FamilyException>()),
        );
      });
    },
  );
}
