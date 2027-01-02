import 'dart:convert';

import 'package:serverpod/serverpod.dart';

import '../family/family_service.dart';
import '../family/permissions.dart';
import '../generated/protocol.dart';
import '../shopping/shopping_catalog.dart';
import '../telegram/telegram_bot.dart';

/// Phones send their new and changed records here, and fetch what changed
/// on the server since their last sync. The permission checks decide what
/// each member may save and what they receive.
class SyncEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// The most records sent or fetched in one call.
  static const batchSize = 500;

  /// Saves the phone's records. Setup (currencies, accounts, categories) is
  /// saved before entries, so an entry can use an account sent with it.
  /// When the server already has a later change of a record, the server's
  /// copy is kept and sent back to the phone on its next fetch.
  Future<PushResult> push(Session session, List<SyncChange> changes) =>
      pushAs(session, currentUser(session), changes);

  /// [push] for the member [user]: the phones' own calls, and the Telegram
  /// bot's entries for the member a Telegram account is linked to. The same
  /// permission checks apply either way.
  static Future<PushResult> pushAs(
    Session session,
    UuidValue user,
    List<SyncChange> changes,
  ) async {
    if (changes.length > batchSize) {
      throw familyError('too_many', 'Bir martada juda koʻp yozuv yuborildi.');
    }
    final userId = user.toString();
    final newItems = <String>[];
    var familyId = 0;
    final result = await session.db.transaction((tx) async {
      final ctx = await loadContextFor(session, user, transaction: tx);
      // Lock the family row, so two phones get different change numbers.
      final family = (await Family.db.findById(
        session,
        ctx.family.id!,
        transaction: tx,
        lockMode: LockMode.forUpdate,
      ))!;
      var counter = family.changeCounter;
      final accepted = <String>[];
      final rejected = <String>[];
      familyId = family.id!;
      var ownersChanged = false;
      final accountOwners = await _accountOwners(
        session,
        family.id!,
        transaction: tx,
      );

      final sorted = [...changes]
        ..sort(
          (a, b) =>
              syncKinds.indexOf(a.kind).compareTo(syncKinds.indexOf(b.kind)),
        );
      for (final c in sorted) {
        final data = _parse(c);
        if (data == null) {
          rejected.add(c.recordId);
          continue;
        }
        final existing = await SyncRecord.db.findFirstRow(
          session,
          where: (r) =>
              r.familyId.equals(family.id!) &
              r.kind.equals(c.kind) &
              r.recordId.equals(c.recordId),
          transaction: tx,
        );
        if (!_allowed(ctx, c, data, existing, userId, accountOwners)) {
          rejected.add(c.recordId);
          continue;
        }
        counter++;
        if (existing != null && existing.updatedAt.isAfter(c.updatedAt)) {
          // The server has a later change: keep it, and send it again.
          await SyncRecord.db.updateRow(
            session,
            existing.copyWith(seq: counter),
            transaction: tx,
          );
          accepted.add(c.recordId);
          continue;
        }
        final isEntry = c.kind == kindEntry;
        final isGoal = c.kind == kindGoal;
        final isRecurring = c.kind == kindRecurring;
        final createdBy = existing?.createdBy ?? userId;
        final isShop = shoppingKinds.contains(c.kind);
        if (isEntry || isRecurring || isShop) {
          data['createdBy'] = createdBy;
        }
        if (c.kind == kindShopping && existing != null) {
          // An app from before the Smart list sends an item without its
          // product and quantity: keep the ones the server has.
          final old = jsonDecode(existing.data) as Map<String, dynamic>;
          for (final k in _itemExtras) {
            if (!data.containsKey(k) && old.containsKey(k)) data[k] = old[k];
          }
        }
        final owner = c.kind == kindAccount
            ? _nonEmpty(data['ownerUserId'])
            : null;
        final record = SyncRecord(
          id: existing?.id,
          familyId: family.id!,
          kind: c.kind,
          recordId: c.recordId,
          data: jsonEncode(data),
          seq: counter,
          deleted: c.deleted,
          createdBy: createdBy,
          accountId: isEntry || isGoal || isRecurring
              ? data['accountId'] as String
              : null,
          toAccountId: isEntry || isRecurring
              ? _nonEmpty(data['toAccountId'])
              : null,
          ownerUserId: owner,
          updatedAt: c.updatedAt,
        );
        if (c.kind == kindShopping && existing == null && !c.deleted) {
          final q = data['quantity'];
          newItems.add(
            q is num
                ? ShopLine(
                    name: data['name'] as String,
                    groupKey: '',
                    quantity: q.toDouble(),
                    unit: data['unit'] as String?,
                  ).label
                : data['name'] as String,
          );
        }
        if (existing == null) {
          await SyncRecord.db.insertRow(session, record, transaction: tx);
        } else {
          await SyncRecord.db.updateRow(session, record, transaction: tx);
        }
        if (c.kind == kindAccount) {
          if (existing != null && existing.ownerUserId != owner) {
            ownersChanged = true;
          }
          accountOwners[c.recordId] = owner;
        }
        accepted.add(c.recordId);
      }
      await Family.db.updateRow(
        session,
        family.copyWith(changeCounter: counter),
        transaction: tx,
      );
      // An account that became personal (or shared) changes who sees it.
      if (ownersChanged) {
        await bumpAllPermissions(session, family.id!, transaction: tx);
      }
      return PushResult(accepted: accepted, rejected: rejected);
    });
    // Whoever is shopping now hears of new items on the list.
    final bot = TelegramBot.instance;
    if (bot != null && newItems.isNotEmpty) {
      try {
        await bot.shopping.notifyAdded(session, familyId, userId, newItems);
      } catch (e, st) {
        session.log(
          'Shopping list news failed: ${e.runtimeType}',
          level: LogLevel.warning,
          stackTrace: st,
        );
      }
    }
    return result;
  }

  /// Records changed since [since] that the caller may see, with their
  /// family. When [knownPermissionsVersion] is not the caller's current one,
  /// nothing is sent and the phone is told to fetch everything again.
  /// Debts and the entries that move their money are left out: apps before
  /// 0.7.0 use this and cannot show them.
  Future<PullResult> pull(
    Session session,
    int since,
    int knownPermissionsVersion,
  ) => _pull(session, since, knownPermissionsVersion, withDebts: false);

  /// The same as [pull], with debts (the caller's own, or everyone's for the
  /// owner and Admins) and the entries that move their money. Used from app
  /// version 0.7.0 on.
  Future<PullResult> pullWithDebts(
    Session session,
    int since,
    int knownPermissionsVersion,
  ) => _pull(session, since, knownPermissionsVersion, withDebts: true);

  Future<PullResult> _pull(
    Session session,
    int since,
    int knownPermissionsVersion, {
    required bool withDebts,
  }) async {
    final ctx = await loadContext(session);
    final state = await buildState(session, ctx);
    if (knownPermissionsVersion != ctx.me.permissionsVersion) {
      return PullResult(
        resetRequired: true,
        records: [],
        nextSince: 0,
        hasMore: true,
        state: state,
      );
    }
    final rows = await SyncRecord.db.find(
      session,
      where: (r) => r.familyId.equals(ctx.family.id!) & (r.seq > since),
      orderBy: (r) => r.seq,
      limit: batchSize,
    );
    final owners = await _accountOwners(session, ctx.family.id!);
    Level level(String? accountId) => accountId == null
        ? Level.none
        : accountLevel(
            ctx.me,
            accountId: accountId,
            accountOwner: owners[accountId],
            overrides: ctx.overrides,
          );
    final visible = [
      for (final r in rows)
        if (switch (r.kind) {
          kindAccount => level(r.recordId) != Level.none,
          // A goal is seen by those who see the account its money is in.
          kindGoal => level(r.accountId) != Level.none,
          kindDebt =>
            withDebts &&
                (r.createdBy == ctx.me.userId.toString() ||
                    seesAllDebts(ctx.me)),
          // A repeating payment is seen, like an entry, by those who see
          // one of its accounts.
          kindRecurring =>
            level(r.accountId) != Level.none ||
                level(r.toAccountId) != Level.none,
          kindEntry =>
            (withDebts || !_movesDebt(r.data)) &&
                (level(r.accountId) != Level.none ||
                    level(r.toAccountId) != Level.none),
          _ => true,
        })
          SyncChange(
            kind: r.kind,
            recordId: r.recordId,
            data: r.data,
            deleted: r.deleted,
            updatedAt: r.updatedAt,
            createdBy: r.createdBy,
          ),
    ];
    return PullResult(
      resetRequired: false,
      records: visible,
      nextSince: rows.isEmpty ? since : rows.last.seq,
      hasMore: rows.length == batchSize,
      state: state,
    );
  }

  /// Each account's personal owner (null when shared), by account id.
  static Future<Map<String, String?>> _accountOwners(
    Session session,
    int familyId, {
    Transaction? transaction,
  }) async {
    final rows = await SyncRecord.db.find(
      session,
      where: (r) => r.familyId.equals(familyId) & r.kind.equals(kindAccount),
      transaction: transaction,
    );
    return {for (final r in rows) r.recordId: r.ownerUserId};
  }

  /// The record's fields, or null when they are not what its kind needs.
  static Map<String, dynamic>? _parse(SyncChange c) {
    if (!syncKinds.contains(c.kind) || c.data.length > 20000) return null;
    Object? decoded;
    try {
      decoded = jsonDecode(c.data);
    } on FormatException {
      return null;
    }
    if (decoded is! Map<String, dynamic>) return null;
    if (decoded['id'] != c.recordId) return null;
    bool isText(String k) => decoded is Map && decoded[k] is String;
    bool isInt(String k) => decoded is Map && decoded[k] is int;
    final ok = switch (c.kind) {
      kindCurrency => isText('code') && isText('symbol') && isInt('decimals'),
      kindAccount => isText('name') && isText('currencyId'),
      kindCategory => isText('name') && isText('kind'),
      kindRate =>
        isText('currencyId') &&
            isText('month') &&
            isText('rate') &&
            num.tryParse(decoded['rate'] as String) != null,
      kindBudget =>
        isText('categoryId') &&
            isText('month') &&
            isInt('amount') &&
            isText('currencyId'),
      kindGoal =>
        isText('name') &&
            isInt('target') &&
            isText('currencyId') &&
            isText('accountId'),
      kindDebt =>
        (decoded['direction'] == 'lent' ||
                decoded['direction'] == 'borrowed') &&
            isText('personName') &&
            isInt('amount') &&
            (decoded['amount'] as int) > 0 &&
            isText('currencyId'),
      kindRecurring =>
        recurringEntryTypes.contains(decoded['type']) &&
            recurringFrequencies.contains(decoded['frequency']) &&
            isInt('amount') &&
            (decoded['amount'] as int) > 0 &&
            isText('accountId') &&
            isText('currencyId') &&
            isInt('startDate') &&
            (decoded['type'] != 'transfer' ||
                (isText('toAccountId') && isInt('toAmount'))),
      kindEntry =>
        isText('type') &&
            isInt('amount') &&
            isText('accountId') &&
            isText('currencyId') &&
            (decoded['type'] != 'transfer' ||
                (isText('toAccountId') && isInt('toAmount'))) &&
            (!debtEntryTypes.contains(decoded['type']) || isText('debtId')),
      kindShopping =>
        _shopName(decoded['name'], shoppingNameMax) &&
            decoded['checked'] is bool &&
            _optText(decoded['productId'], 220) &&
            _optText(decoded['groupKey'], 40) &&
            _quantityOk(decoded['quantity']) &&
            (decoded['unit'] == null ||
                shoppingUnits.contains(decoded['unit'])),
      kindShopProduct =>
        _shopName(decoded['name'], shoppingNameMax) &&
            c.recordId.length <= 220 &&
            _optText(decoded['groupKey'], 40) &&
            decoded['groupKey'] != null &&
            shoppingUnits.contains(decoded['unit']) &&
            decoded['favorite'] is bool,
      kindShopTemplate =>
        _shopName(decoded['name'], 100) && _linesOk(decoded['itemsJson']),
      kindShopTrip =>
        isInt('finishedAt') &&
            _optText(decoded['entryId'], 100) &&
            _optText(decoded['entryIds'], 2000) &&
            _optText(decoded['store'], 100) &&
            (decoded['total'] == null ||
                (decoded['total'] is int && (decoded['total'] as int) >= 0)) &&
            _linesOk(decoded['itemsJson']),
      kindShopGroup =>
        c.recordId.length <= 40 &&
            isText('categoryId') &&
            (decoded['categoryId'] as String).length <= 100,
      _ => false,
    };
    return ok ? decoded : null;
  }

  /// A shopping item's fields from the Smart list on.
  static const _itemExtras = ['productId', 'quantity', 'unit', 'groupKey'];

  static bool _shopName(Object? v, int max) =>
      v is String && v.trim().isNotEmpty && v.length <= max;

  static bool _optText(Object? v, int max) =>
      v == null || (v is String && v.length <= max);

  static bool _quantityOk(Object? v) =>
      v == null || (v is num && v > 0 && v <= 100000);

  /// A template's or a trip's items: a JSON list of items with names.
  static bool _linesOk(Object? v) {
    if (v is! String || v.length > 15000) return false;
    try {
      final list = jsonDecode(v);
      return list is List &&
          list.length <= shopLinesMax &&
          list.every(
            (i) =>
                i is Map &&
                _shopName(i['name'], shoppingNameMax) &&
                _quantityOk(i['quantity']) &&
                (i['price'] == null ||
                    (i['price'] is num && (i['price'] as num) >= 0)) &&
                (i['unit'] == null || shoppingUnits.contains(i['unit'])),
          );
    } on FormatException {
      return false;
    }
  }

  static bool _allowed(
    MemberContext ctx,
    SyncChange c,
    Map<String, dynamic> data,
    SyncRecord? existing,
    String userId,
    Map<String, String?> owners,
  ) {
    if (isSetupKind(c.kind)) return ctx.canManageSetup;
    // Everyone in the family adds, ticks, changes and removes items on the
    // shopping list, and its products, templates and trips, Children
    // included.
    if (shoppingKinds.contains(c.kind)) return true;
    Level level(String? accountId) =>
        accountId == null || !owners.containsKey(accountId)
        ? Level.none
        : accountLevel(
            ctx.me,
            accountId: accountId,
            accountOwner: owners[accountId],
            overrides: ctx.overrides,
          );
    if (c.kind == kindBudget) return ctx.canManageBudgets;
    if (c.kind == kindDebt) {
      // Their own debts, or anyone's for the owner and Admins who may
      // change others' records.
      if (!isOwner(ctx.me) && !ctx.me.canAddEntries) return false;
      final mine = existing == null || existing.createdBy == userId;
      return mine ||
          (seesAllDebts(ctx.me) && (isOwner(ctx.me) || ctx.me.canEditOthers));
    }
    if (c.kind == kindGoal) {
      // They must also see the account the goal's money is in, now and
      // before the change.
      return ctx.canManageBudgets &&
          [
            data['accountId'] as String,
            ?existing?.accountId,
          ].every((a) => level(a) != Level.none);
    }
    final accounts = {
      data['accountId'] as String,
      ?_nonEmpty(data['toAccountId']),
      ?existing?.accountId,
      ?existing?.toAccountId,
    };
    if (!accounts.every((a) => level(a) == Level.add)) return false;
    final mine = existing == null || existing.createdBy == userId;
    return mine || isOwner(ctx.me) || ctx.me.canEditOthers;
  }

  static String? _nonEmpty(Object? v) => v is String && v.isNotEmpty ? v : null;

  /// Whether a saved entry moves money for a debt.
  static bool _movesDebt(String data) {
    if (!data.contains('debt')) return false;
    try {
      final d = jsonDecode(data);
      return d is Map && debtEntryTypes.contains(d['type']);
    } on FormatException {
      return false;
    }
  }
}
