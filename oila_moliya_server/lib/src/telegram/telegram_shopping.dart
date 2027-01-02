import 'dart:convert';

import 'package:serverpod/serverpod.dart';

import '../cheque/cheque_text.dart';
import '../family/permissions.dart';
import '../generated/protocol.dart';
import '../shopping/shopping_catalog.dart';
import '../shopping/trip_split.dart';
import '../sync/sync_endpoint.dart';
import 'telegram_alerts.dart';
import 'telegram_api.dart';
import 'telegram_book.dart';
import 'telegram_charts.dart';
import 'telegram_entries.dart';
import 'quick_entry.dart';

const _tashkent = Duration(hours: 5);

/// One shopping list item's text, tidied as the app tidies it: spaces
/// joined, the first letter made capital, cut at [shoppingNameMax].
String cleanShoppingName(String text) {
  var t = text.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (t.isEmpty) return t;
  t = t[0].toUpperCase() + t.substring(1);
  return t.length > shoppingNameMax ? t.substring(0, shoppingNameMax) : t;
}

/// Splits typed text into items at new lines and commas, as the app does.
/// A comma between digits ("1,5 kg") is a decimal, not a split.
List<String> splitShoppingText(String text) => [
  for (final piece in text.split(RegExp(r'\n|,(?!\d)|(?<!\d),')))
    if (cleanShoppingName(piece) case final n when n.isNotEmpty) n,
];

/// The family's food category (the app's starting Oziq-ovqat, found by its
/// icon even when renamed), or null when there is none.
String? foodCategoryId(Book book) {
  final mains = book.mainCategories('expense');
  return (mains.where((c) => c.icon == 'food').firstOrNull ??
          mains
              .where((c) => c.name.toLowerCase().startsWith('oziq'))
              .firstOrNull)
      ?.id;
}

/// One item on the family's list, as the bot shows it.
class ShopItem {
  ShopItem(this.id, this.data);

  final String id;
  final Map<String, dynamic> data;

  String get name => data['name'] as String? ?? '';

  /// The item with its product worked out: from the app's fields, or read
  /// from its text ("Sut 2 l") as the app does.
  ShopLine get shopLine {
    final id = data['productId'] as String?;
    if (id == null) return ShopLine.parse(name);
    return ShopLine(
      name: name,
      groupKey:
          data['groupKey'] as String? ??
          productByKey(id)?.group ??
          groupOther.key,
      productId: id,
      quantity: (data['quantity'] as num?)?.toDouble(),
      unit: data['unit'] as String?,
    );
  }

  /// "Sut 2 l".
  String get label => shopLine.label;

  /// As a finished trip keeps it.
  Map<String, dynamic> get line => shopLine.toJson();
  bool get checked => data['checked'] == true;
  String get createdBy => data['createdBy'] as String? ?? '';
  int get createdAt => (data['createdAt'] as num?)?.toInt() ?? 0;
}

/// The shopping list in the bot (shopping list stage 2). The Bozorlik button
/// shows the family's list with a button per item to tick it, and turns on
/// list mode: every message is added to the list until Tayyor is pressed.
/// Bozordaman marks the person as the one shopping now; until they press
/// Bozordan qaytdim, they get a message for each item someone else adds,
/// in the app or the bot (not between 22:00 and 8:00).
class ShoppingFlow {
  ShoppingFlow(this.api, this.now, this.entries);

  final TelegramApi api;
  final DateTime Function() now;
  final EntryFlow entries;

  static const btnShopping = '🛒 Bozorlik';
  static const _modeKind = 'shopmode';
  static const _shopperKind = 'shopper';
  static const _tripKind = 'shoptrip';

  /// How long the bot waits for a finished trip's total.
  static const tripWait = Duration(minutes: 30);

  /// The longest note a trip's expense gets.
  static const tripNoteMax = 300;
  static const listKind = 'shoplist';

  /// Items that get their own button on the list message.
  static const maxButtons = 40;

  /// Handles the Bozorlik button, /bozorlik, and text typed in list mode.
  /// Returns false for anything else.
  Future<bool> onText(
    Session s,
    TelegramLink link,
    int chatId,
    String text, {
    required bool isMenuButton,
  }) async {
    if (text == btnShopping ||
        text == '/bozorlik' ||
        text.startsWith('/bozorlik@')) {
      await _setMode(s, link, true);
      await _sendList(s, link, chatId, opening: true);
      return true;
    }
    if (text.isEmpty || text.startsWith('/') || isMenuButton) {
      if (text.isNotEmpty) await _clearTrip(s, link);
      return false;
    }
    final trip = await _trip(s, link);
    if (trip != null && chequeLinkIn(text) == null) {
      await _tripTotal(s, link, chatId, trip, text);
      return true;
    }
    if (!await _inMode(s, link)) return false;
    final names = [
      for (final piece in splitShoppingText(text)) ...splitSpokenText(piece),
    ];
    if (names.isEmpty) return false;
    final added = await _add(s, link, names);
    final row = await _newRow(s, link, {'ids': <String>[]});
    await api.call('sendMessage', {
      'chat_id': chatId,
      'text':
          '✅ Roʻyxatga qoʻshildi: ${added.join(', ')}\n\n'
          'Yana yozing yoki Tayyor ni bosing.',
      'reply_markup': {
        'inline_keyboard': [
          [
            _button('📋 Roʻyxat', row, 'v'),
            _button('✔️ Tayyor', row, 't'),
          ],
        ],
      },
    });
    return true;
  }

  /// A press on a button of a list message ([row] is its pending row).
  Future<void> onCallback(
    Session s,
    TelegramLink link,
    int chatId,
    int messageId,
    TelegramPending row,
    String choice,
  ) async {
    final data = jsonDecode(row.data) as Map<String, dynamic>;
    final ids = [for (final i in data['ids'] as List? ?? const []) '$i'];
    if (choice == 't') {
      await _setMode(s, link, false);
      await _send(
        chatId,
        '✔️ Roʻyxat yozildi. Endi yozganlaringiz odatdagidek yozuv boʻladi. '
        'Roʻyxatni yana ochish: 🛒 Bozorlik.',
      );
      return;
    }
    if (choice == 'v') {
      await _sendList(s, link, chatId);
      return;
    }
    if (choice == 'x') {
      await _startTrip(s, link, chatId);
      return;
    }
    if (choice == 'b' || choice == 'q') {
      await _setShopper(s, link, choice == 'b');
      if (choice == 'b') {
        await _send(
          chatId,
          '🛍 Siz bozordasiz. Kimdir roʻyxatga narsa qoʻshsa, sizga xabar '
          'keladi. Qaytganda Bozordan qaytdim ni bosing.',
        );
      } else {
        await _send(chatId, '🏠 Bozordan qaytdingiz. Xabarlar toʻxtadi.');
      }
      if (ids.isNotEmpty || data['list'] == true) {
        await _sendList(s, link, chatId, editRow: row, messageId: messageId);
      }
      return;
    }
    if (choice == 'c') {
      final items = await _items(s, link.familyId);
      final ticked = [
        for (final i in items)
          if (i.checked) i,
      ];
      await _push(s, link, [for (final i in ticked) (i, i.data, true)]);
      await _sendList(s, link, chatId, editRow: row, messageId: messageId);
      return;
    }
    final m = RegExp(r'^i(\d+)$').firstMatch(choice);
    if (m == null) return;
    final index = int.parse(m[1]!);
    if (index >= ids.length) return;
    final items = await _items(s, link.familyId);
    final item = items.where((i) => i.id == ids[index]).firstOrNull;
    if (item != null) {
      final checked = !item.checked;
      await _push(s, link, [
        (
          item,
          {
            ...item.data,
            'checked': checked,
            'checkedBy': checked ? link.userId.toString() : '',
          },
          false,
        ),
      ]);
    }
    await _sendList(s, link, chatId, editRow: row, messageId: messageId);
  }

  // ------------------------------------------------------ the shopper's news

  /// Tells whoever is shopping now in [familyId] that [addedBy] put [names]
  /// on the list. The one who added them is not told. Called after items
  /// are saved, from the app or the bot.
  Future<void> notifyAdded(
    Session s,
    int familyId,
    String addedBy,
    List<String> names,
  ) async {
    if (names.isEmpty) return;
    final t = now().toUtc().add(_tashkent);
    if (t.hour >= AlertFlow.quietFrom || t.hour < AlertFlow.quietTo) return;
    final links = await TelegramLink.db.find(
      s,
      where: (l) => l.familyId.equals(familyId),
    );
    final others = [
      for (final l in links)
        if (l.userId.toString() != addedBy) l,
    ];
    if (others.isEmpty) return;
    final shoppers = await TelegramPending.db.find(
      s,
      where: (p) =>
          p.kind.equals(_shopperKind) &
          p.telegramUserId.inSet({for (final l in others) l.telegramUserId}),
    );
    if (shoppers.isEmpty) return;
    final who = await _names(s, familyId);
    final by = who[addedBy] ?? 'Kimdir';
    for (final l in others) {
      if (!shoppers.any((p) => p.telegramUserId == l.telegramUserId)) continue;
      final row = await _newRow(s, l, {'ids': <String>[], 'list': true});
      await api.call('sendMessage', {
        'chat_id': l.chatId,
        'text': '🛒 $by roʻyxatga qoʻshdi: ${names.join(', ')}',
        'reply_markup': {
          'inline_keyboard': [
            [
              _button('📋 Roʻyxat', row, 'v'),
              _button('🏠 Bozordan qaytdim', row, 'q'),
            ],
          ],
        },
      });
    }
  }

  // ------------------------------------------------------------- the list

  Future<void> _sendList(
    Session s,
    TelegramLink link,
    int chatId, {
    bool opening = false,
    TelegramPending? editRow,
    int? messageId,
  }) async {
    final items = await _items(s, link.familyId);
    final left = [
      for (final i in items)
        if (!i.checked) i,
    ];
    final ticked = [
      for (final i in items)
        if (i.checked) i,
    ];
    final shopping = await _isShopper(s, link);
    final who = await _names(s, link.familyId);
    final shared = who.length > 1;
    String line(ShopItem i) {
      final by = shared ? who[i.createdBy] : null;
      return by == null ? i.label : '${i.label} · $by';
    }

    final prices = await _prices(s, link.familyId);
    var estimate = 0;
    for (final i in left) {
      final l = i.shopLine;
      estimate += prices[l.productId]?.costOf(l.quantity, l.unit) ?? 0;
    }
    final b = StringBuffer('🛒 Bozorlik roʻyxati');
    if (items.isEmpty) {
      b.write('\n\nRoʻyxat boʻsh.');
    } else {
      b.write('\n${ticked.length}/${items.length} olindi');
      if (estimate > 0) b.write(' · ≈ ${formatMinor(estimate, 0)} soʻm');
      if (left.isNotEmpty) {
        for (final g in shopGroups) {
          final inGroup = [
            for (final i in left)
              if (i.shopLine.groupKey == g.key) i,
          ];
          if (inGroup.isEmpty) continue;
          b.write('\n\n${g.emoji} ${g.name}');
          for (final i in inGroup) {
            final l = i.shopLine;
            final cost = prices[l.productId]?.costOf(l.quantity, l.unit);
            b.write('\n• ${line(i)}');
            if (cost != null) b.write(' · ≈ ${formatMinor(cost, 0)}');
          }
        }
      } else {
        b.write('\n\nHammasi olingan.');
      }
      if (ticked.isNotEmpty) {
        b.write('\n\nOlingan (${ticked.length}):');
        for (final i in ticked) {
          b.write('\n✓ ${i.label}');
        }
      }
    }
    if (opening) {
      b.write(
        '\n\n✍️ Nima olish kerakligini yozing, masalan: sut 2 l, non 3. '
        'Har bir xabar roʻyxatga qoʻshiladi. Tugatganda Tayyor ni bosing.',
      );
    }
    if (shopping) b.write('\n\n🛍 Siz bozordasiz.');
    var text = b.toString();
    if (text.length > 3900) text = '${text.substring(0, 3900)}…';

    final shown = [...left, ...ticked].take(maxButtons).toList();
    final data = {
      'ids': [for (final i in shown) i.id],
      'list': true,
    };
    final TelegramPending row;
    if (editRow != null) {
      row = await TelegramPending.db.updateRow(
        s,
        editRow.copyWith(data: jsonEncode(data)),
      );
    } else {
      row = await _newRow(s, link, data);
    }
    final keyboard = [
      for (final (index, i) in shown.indexed)
        [_button('${i.checked ? '✅' : '⬜'} ${i.label}', row, 'i$index')],
      [
        shopping
            ? _button('🏠 Bozordan qaytdim', row, 'q')
            : _button('🛍 Bozordaman', row, 'b'),
        _button('✔️ Tayyor', row, 't'),
      ],
      if (ticked.isNotEmpty) [_button('🏁 Xarid tugadi', row, 'x')],
      if (ticked.isNotEmpty)
        [_button('🧹 Olinganlarni olib tashlash', row, 'c')],
    ];
    final markup = {'inline_keyboard': keyboard};
    if (editRow != null && messageId != null) {
      await api.call('editMessageText', {
        'chat_id': chatId,
        'message_id': messageId,
        'text': text,
        'reply_markup': markup,
      });
    } else {
      await api.call('sendMessage', {
        'chat_id': chatId,
        'text': text,
        'reply_markup': markup,
      });
    }
  }

  /// The family's list: items to buy first, in the order added, then
  /// ticked ones.
  Future<List<ShopItem>> _items(Session s, int familyId) async {
    final rows = await SyncRecord.db.find(
      s,
      where: (r) =>
          r.familyId.equals(familyId) &
          r.kind.equals(kindShopping) &
          r.deleted.equals(false),
    );
    final items = [
      for (final r in rows)
        ShopItem(r.recordId, {
          ...jsonDecode(r.data) as Map<String, dynamic>,
          'createdBy': r.createdBy,
          'updatedAt': r.updatedAt.millisecondsSinceEpoch,
        }),
    ];
    items.sort((a, b) {
      if (a.checked != b.checked) return a.checked ? 1 : -1;
      return a.createdAt.compareTo(b.createdAt);
    });
    return items;
  }

  /// Family members' names, by auth user id.
  Future<Map<String, String>> _names(Session s, int familyId) async {
    final members = await FamilyMember.db.find(
      s,
      where: (m) => m.familyId.equals(familyId),
    );
    return {for (final m in members) m.userId.toString(): m.displayName};
  }

  /// Adds typed items, read into products and quantities as the app does.
  /// A product already waiting on the list gets the new quantity added.
  /// Returns what was added, as shown.
  Future<List<String>> _add(
    Session s,
    TelegramLink link,
    List<String> names,
  ) async {
    final t = now().toUtc();
    final waiting = [
      for (final i in await _items(s, link.familyId))
        if (!i.checked) i,
    ];
    final changes = <SyncChange>[];
    final shown = <String>[];
    final grown = <(ShopItem, Map<String, dynamic>, bool)>[];
    for (final (n, name) in names.indexed) {
      final line = ShopLine.parse(name);
      final same = waiting
          .where((i) => i.shopLine.productId == line.productId)
          .firstOrNull;
      if (same != null) {
        final old = same.shopLine;
        final q = line.quantity;
        if (q != null && (old.quantity == null || old.unit == line.unit)) {
          final merged = ShopLine(
            name: old.name,
            groupKey: old.groupKey,
            productId: old.productId,
            quantity: (old.quantity ?? 0) + q,
            unit: line.unit,
          );
          grown.add((same, {...same.data, ..._fields(merged)}, false));
          shown.add(merged.label);
        } else {
          shown.add(old.label);
        }
        continue;
      }
      // A microsecond apart, so items typed together keep their order.
      final at = t.add(Duration(microseconds: n));
      final id = const Uuid().v4();
      changes.add(
        SyncChange(
          kind: kindShopping,
          recordId: id,
          data: jsonEncode({
            'id': id,
            ..._fields(line),
            'checked': false,
            'checkedBy': '',
            'createdBy': link.userId.toString(),
            'createdAt': at.millisecondsSinceEpoch,
            'updatedAt': at.millisecondsSinceEpoch,
          }),
          deleted: false,
          updatedAt: at,
        ),
      );
      shown.add(line.label);
    }
    final r = await SyncEndpoint.pushAs(s, link.userId, changes);
    await _push(s, link, grown);
    final refused = {
      for (final c in changes)
        if (!r.accepted.contains(c.recordId))
          ShopLine.fromJson(jsonDecode(c.data) as Map<String, dynamic>).label,
    };
    return [
      for (final l in shown)
        if (!refused.contains(l)) l,
    ];
  }

  /// An item's fields as the app saves them.
  static Map<String, dynamic> _fields(ShopLine l) => {
    'name': cleanShoppingName(l.name),
    'productId': l.productId,
    'quantity': l.quantity,
    'unit': l.quantity == null ? null : l.unit,
    'groupKey': l.groupKey,
  };

  /// The last price of each product, from the family's recent trips.
  Future<Map<String, PricePoint>> _prices(Session s, int familyId) async {
    final rows = await SyncRecord.db.find(
      s,
      where: (r) =>
          r.familyId.equals(familyId) &
          r.kind.equals(kindShopTrip) &
          r.deleted.equals(false),
      orderByList: (r) => [r.seq.desc()],
      limit: 200,
    );
    return latestPrices([
      for (final r in rows)
        if (jsonDecode(r.data) case final Map<String, dynamic> d)
          TripPrices(
            DateTime.fromMillisecondsSinceEpoch(
              (d['finishedAt'] as num?)?.toInt() ?? 0,
              isUtc: true,
            ),
            d['store'] as String?,
            [
              if (jsonDecode(d['itemsJson'] as String? ?? '[]')
                  case final List list)
                for (final l in list)
                  if (l is Map<String, dynamic>) ShopLine.fromJson(l),
            ],
          ),
    ]);
  }

  /// The food report of [month]: a picture of spending by group, then the
  /// products that cost most and how prices moved. Nothing is sent for a
  /// month with no priced trips.
  Future<void> sendFoodReport(
    Session s,
    TelegramLink link,
    int year,
    int month,
  ) async {
    final rows = await SyncRecord.db.find(
      s,
      where: (r) =>
          r.familyId.equals(link.familyId) &
          r.kind.equals(kindShopTrip) &
          r.deleted.equals(false),
      orderByList: (r) => [r.seq.desc()],
      limit: 500,
    );
    final report = foodReport(
      [
        for (final r in rows)
          if (jsonDecode(r.data) case final Map<String, dynamic> d)
            TripPrices(
              DateTime.fromMillisecondsSinceEpoch(
                (d['finishedAt'] as num?)?.toInt() ?? 0,
                isUtc: true,
              ).add(_tashkent),
              d['store'] as String?,
              [
                if (jsonDecode(d['itemsJson'] as String? ?? '[]')
                    case final List list)
                  for (final l in list)
                    if (l is Map<String, dynamic>) ShopLine.fromJson(l),
              ],
            ),
      ],
      year,
      month,
    );
    if (report.isEmpty) return;
    const months = [
      'Yanvar',
      'Fevral',
      'Mart',
      'Aprel',
      'May',
      'Iyun',
      'Iyul',
      'Avgust',
      'Sentabr',
      'Oktabr',
      'Noyabr',
      'Dekabr',
    ];
    final title = '${months[month - 1]} $year';
    String som(int v) => '${formatMinor(v, 0)} soʻm';
    final slices = <(String, String, int)>[
      for (final (g, v) in report.byGroup.take(7)) (g.name, som(v), v),
    ];
    final rest = report.byGroup.skip(7).fold<int>(0, (a, e) => a + e.$2);
    if (rest > 0) slices.add(('Boshqalar', som(rest), rest));
    final picture = ringChart(
      title: 'Oziq-ovqat: $title',
      subtitle: '${report.trips} ta xarid',
      centre: formatMinor(report.priced, 0),
      slices: slices,
    );
    await api.sendPhoto(
      link.chatId,
      picture,
      caption: '🛒 Oziq-ovqat hisoboti, $title: ${som(report.priced)}',
    );
    final b = StringBuffer('Eng koʻp pul ketganlar:');
    for (final (i, (l, v)) in report.top.take(5).indexed) {
      b.write('\n${i + 1}. ${l.emoji} ${l.name} · ${som(v)}');
    }
    if (report.changes.isNotEmpty) {
      b.write('\n\nNarxlar oʻtgan oyga nisbatan:');
      for (final (l, pct) in report.changes) {
        b.write('\n${l.emoji} ${l.name} ${pct > 0 ? '+' : ''}$pct%');
      }
    }
    if (report.unplanned > 0) {
      b.write('\n\nRoʻyxatda yoʻq edi: ${som(report.unplanned)}');
    }
    await _send(link.chatId, b.toString());
  }

  /// Each group's category id, as the family set them in the app.
  Future<Map<String, String>> _groupCategories(Session s, int familyId) async {
    final rows = await SyncRecord.db.find(
      s,
      where: (r) =>
          r.familyId.equals(familyId) &
          r.kind.equals(kindShopGroup) &
          r.deleted.equals(false),
    );
    return {
      for (final r in rows)
        if ((jsonDecode(r.data) as Map)['categoryId'] case final String c)
          r.recordId: c,
    };
  }

  /// Saves changed items as [link]'s member: (item, new data, deleted).
  Future<void> _push(
    Session s,
    TelegramLink link,
    List<(ShopItem, Map<String, dynamic>, bool)> changes,
  ) async {
    if (changes.isEmpty) return;
    final t = now().toUtc();
    final out = <SyncChange>[];
    for (final (item, data, deleted) in changes) {
      // Later than the item's last change, or the server keeps that one.
      final last = (item.data['updatedAt'] as num?)?.toInt() ?? 0;
      final at = t.millisecondsSinceEpoch > last
          ? t
          : DateTime.fromMillisecondsSinceEpoch(last + 1, isUtc: true);
      out.add(
        SyncChange(
          kind: kindShopping,
          recordId: item.id,
          data: jsonEncode({...data, 'updatedAt': at.millisecondsSinceEpoch}),
          deleted: deleted,
          updatedAt: at,
        ),
      );
    }
    await SyncEndpoint.pushAs(s, link.userId, out);
  }

  // ---------------------------------------------------------- the trip

  /// Xarid tugadi: the ticked items become one expense. The bot asks for
  /// the total, or a photo of the cheque's QR code.
  Future<void> _startTrip(Session s, TelegramLink link, int chatId) async {
    final ticked = [
      for (final i in await _items(s, link.familyId))
        if (i.checked) i,
    ];
    if (ticked.isEmpty) {
      await _send(
        chatId,
        'Hali hech narsa belgilanmagan. Olganlaringizni roʻyxatda bosing.',
      );
      return;
    }
    final book = await Book.load(s, link.userId);
    if (!await entries.mayAdd(book, chatId)) return;
    await _setMode(s, link, false);
    await _clearTrip(s, link);
    // Items whose groups are all in one category are saved there; the
    // split per category needs prices, which only a cheque gives here.
    final groups = await _groupCategories(s, link.familyId);
    final cats = {
      for (final i in ticked) _categoryOf(book, groups, i.shopLine.groupKey),
    };
    await TelegramPending.db.insertRow(
      s,
      TelegramPending(
        telegramUserId: link.telegramUserId,
        kind: _tripKind,
        data: jsonEncode({
          'ids': [for (final i in ticked) i.id],
          'names': [for (final i in ticked) i.label],
          'categoryId': cats.length == 1 ? cats.single : foodCategoryId(book),
        }),
        createdAt: now().toUtc(),
      ),
    );
    await _send(
      chatId,
      '🏁 Xarid tugadi: ${ticked.map((i) => i.label).join(', ')} '
      '(${ticked.length} ta).\n\n'
      'Jami qancha toʻladingiz? Summani yozing, masalan 185000, yoki '
      'chekdagi QR kodni rasmga olib yuboring.',
    );
  }

  /// The trip waiting for its total, or null.
  Future<TelegramPending?> _trip(Session s, TelegramLink link) async {
    final row = await TelegramPending.db.findFirstRow(
      s,
      where: (p) =>
          p.telegramUserId.equals(link.telegramUserId) &
          p.kind.equals(_tripKind),
      orderByList: (p) => [p.id.desc()],
    );
    if (row == null) return null;
    if (now().toUtc().difference(row.createdAt) > tripWait) {
      await _clearTrip(s, link);
      return null;
    }
    return row;
  }

  Future<void> _clearTrip(Session s, TelegramLink link) =>
      TelegramPending.db.deleteWhere(
        s,
        where: (p) =>
            p.telegramUserId.equals(link.telegramUserId) &
            p.kind.equals(_tripKind),
      );

  /// What a trip's expense starts with: the items in the note, the food
  /// category (the person can change it on the saved entry), and the
  /// items' ids to take off the list once it is saved.
  Map<String, dynamic> _tripDraft(Book book, TelegramPending row) {
    final d = jsonDecode(row.data) as Map<String, dynamic>;
    var note = [for (final n in d['names'] as List) '$n'].join(', ');
    if (note.length > tripNoteMax) note = '${note.substring(0, tripNoteMax)}…';
    return {
      'note': note,
      'categoryId': ?(d['categoryId'] as String? ?? foodCategoryId(book)),
      'shopIds': d['ids'],
    };
  }

  /// For a cheque photo or link sent while a trip waits for its total.
  Future<Map<String, dynamic>?> tripDraft(Session s, TelegramLink link) async {
    final row = await _trip(s, link);
    if (row == null) return null;
    return _tripDraft(await Book.load(s, link.userId), row);
  }

  Future<void> _tripTotal(
    Session s,
    TelegramLink link,
    int chatId,
    TelegramPending row,
    String text,
  ) async {
    final q = parseQuickEntry(text);
    if (q == null || q.amount <= 0 || q.type != 'expense') {
      await _send(
        chatId,
        'Jami summani raqam bilan yozing, masalan 185000, yoki chek QR '
        'kodining rasmini yuboring.',
      );
      return;
    }
    final book = await Book.load(s, link.userId);
    if (!await entries.mayAdd(book, chatId)) return;
    await entries.continueDraft(s, link, chatId, book, {
      'type': 'expense',
      'amount': q.amount,
      'cur': ?q.currencyHint,
      'daysAgo': q.daysAgo,
      ..._tripDraft(book, row),
    });
  }

  /// After a trip's expense is saved: the trip goes into the family's
  /// history, its items leave the list, the wait ends, and the person is no
  /// longer shopping.
  Future<void> tripSaved(
    Session s,
    TelegramLink link,
    int chatId,
    List<String> itemIds,
    String entryId,
    Map<String, dynamic> draft,
  ) async {
    await _clearTrip(s, link);
    await _setShopper(s, link, false);
    final items = await _items(s, link.familyId);
    final done = [
      for (final i in items)
        if (itemIds.contains(i.id)) i,
    ];
    var lines = [for (final i in done) i.shopLine];
    var parts = <TripPart>[];
    if (done.isNotEmpty) {
      lines = _withCheque(lines, draft);
      parts = await _split(s, link, entryId, lines, draft);
      await _recordTrip(s, link, lines, entryId, draft, parts);
    }
    await _push(s, link, [for (final i in done) (i, i.data, true)]);
    final left = items.length - done.length;
    if (parts.length > 1) {
      final book = await Book.load(s, link.userId);
      await _send(
        chatId,
        '✂️ Xarid ${parts.length} ta xarajatga boʻlindi: '
        '${[for (final p in parts) '${book.categoryLabel(p.categoryId)} ${formatMinor(p.amount, 0)} soʻm'].join(', ')}.',
      );
    }
    await _send(
      chatId,
      '🧹 ${done.length} ta narsa roʻyxatdan olib tashlandi.'
      '${left == 0 ? ' Roʻyxat boʻsh.' : ' Roʻyxatda yana $left ta qoldi.'}',
    );
  }

  /// A group's category: the one the family picked, if it still exists,
  /// else the food category.
  static String? _categoryOf(
    Book book,
    Map<String, String> groups,
    String group,
  ) {
    final picked = groups[group];
    if (picked != null && book.category(picked) != null) return picked;
    return foodCategoryId(book);
  }

  /// [lines] with the cheque's prices: each cheque line goes to the ticked
  /// item of its product, and the rest are kept as bought though not on
  /// the list.
  static List<ShopLine> _withCheque(
    List<ShopLine> lines,
    Map<String, dynamic> draft,
  ) {
    final cheque = draft['chequeLines'];
    if (cheque is! List || cheque.isEmpty) return lines;
    final prices = <String, int>{};
    final extra = <ShopLine>[];
    final ids = {for (final l in lines) l.productId};
    for (final c in cheque) {
      if (c is! Map) continue;
      final name = c['name'] as String? ?? '';
      final qty = (c['quantity'] as num?)?.toDouble() ?? 1;
      final price = (c['price'] as num?)?.round() ?? 0;
      final p = matchChequeProduct(name, c['mxik'] as String?);
      if (p != null && ids.contains(p.key)) {
        prices[p.key] = (prices[p.key] ?? 0) + price;
        continue;
      }
      final unit = p?.unit ?? (qty == qty.roundToDouble() ? 'dona' : 'kg');
      extra.add(
        ShopLine(
          name: p?.name ?? cleanShoppingName(name),
          groupKey: p?.group ?? groupOther.key,
          productId: p?.key,
          quantity: chequeQty(name, qty, unit),
          unit: unit,
          price: price,
          unplanned: true,
        ),
      );
    }
    return [
      for (final l in lines) l.withPrice(prices[l.productId]),
      ...extra,
    ];
  }

  /// Splits the saved expense [entryId] into one per category, when the
  /// trip has prices and was paid in soʻm: the entry keeps the biggest
  /// part, and the others are new entries beside it. Returns the parts.
  Future<List<TripPart>> _split(
    Session s,
    TelegramLink link,
    String entryId,
    List<ShopLine> lines,
    Map<String, dynamic> draft,
  ) async {
    if (!lines.any((l) => (l.price ?? 0) > 0)) return const [];
    final row = await SyncRecord.db.findFirstRow(
      s,
      where: (r) =>
          r.familyId.equals(link.familyId) &
          r.kind.equals(kindEntry) &
          r.recordId.equals(entryId),
    );
    if (row == null || row.deleted) return const [];
    final entry = jsonDecode(row.data) as Map<String, dynamic>;
    final book = await Book.load(s, link.userId);
    final currency = book.currencies[entry['currencyId']];
    if (currency?.code != 'UZS' || currency?.decimals != 0) return const [];
    final total = (entry['amount'] as num).toInt();
    final groups = await _groupCategories(s, link.familyId);
    final parts = splitTrip(
      lines: lines,
      total: total,
      categoryOf: (g) => _categoryOf(book, groups, g),
      foodCategory: foodCategoryId(book),
    )..sort((a, b) => b.amount.compareTo(a.amount));
    if (parts.length < 2) return parts;
    final store = draft['store'] as String?;
    String noteOf(TripPart p) {
      var note = p.lines.map((l) => l.label).join(', ');
      if (store != null) note = '$store: $note';
      return note.length > tripNoteMax
          ? '${note.substring(0, tripNoteMax)}…'
          : note;
    }

    final t = now().toUtc();
    final last = row.updatedAt.millisecondsSinceEpoch;
    final at = t.millisecondsSinceEpoch > last
        ? t
        : DateTime.fromMillisecondsSinceEpoch(last + 1, isUtc: true);
    final changes = <SyncChange>[];
    for (final (n, p) in parts.indexed) {
      final id = n == 0 ? entryId : const Uuid().v4();
      changes.add(
        SyncChange(
          kind: kindEntry,
          recordId: id,
          data: jsonEncode({
            ...entry,
            'id': id,
            'amount': p.amount,
            'categoryId': p.categoryId,
            'note': noteOf(p),
            if (n > 0) 'createdAt': at.millisecondsSinceEpoch,
            'updatedAt': at.millisecondsSinceEpoch,
          }),
          deleted: false,
          updatedAt: at,
        ),
      );
    }
    final r = await SyncEndpoint.pushAs(s, link.userId, changes);
    if (r.accepted.length != changes.length) {
      // Whatever was refused stays in the one expense already saved.
      return const [];
    }
    return parts;
  }

  /// Keeps a finished trip in the history the app shows.
  Future<void> _recordTrip(
    Session s,
    TelegramLink link,
    List<ShopLine> lines,
    String entryId,
    Map<String, dynamic> draft,
    List<TripPart> parts,
  ) async {
    final at = now().toUtc();
    final id = const Uuid().v4();
    final amount = draft['amount'];
    final cheque = draft['chequeLines'];
    await SyncEndpoint.pushAs(s, link.userId, [
      SyncChange(
        kind: kindShopTrip,
        recordId: id,
        data: jsonEncode({
          'id': id,
          'finishedAt': at.millisecondsSinceEpoch,
          'entryId': entryId,
          'itemsJson': encodeShopLines(lines),
          'store': ?draft['store'],
          if (amount is num && (draft['cur'] == 'UZS' || cheque is List))
            'total': amount.round(),
          'createdBy': link.userId.toString(),
          'createdAt': at.millisecondsSinceEpoch,
          'updatedAt': at.millisecondsSinceEpoch,
        }),
        deleted: false,
        updatedAt: at,
      ),
    ]);
  }

  // ------------------------------------------------------ mode and shopper

  Future<bool> _inMode(Session s, TelegramLink link) async =>
      await TelegramPending.db.findFirstRow(
        s,
        where: (p) =>
            p.telegramUserId.equals(link.telegramUserId) &
            p.kind.equals(_modeKind),
      ) !=
      null;

  Future<void> _setMode(Session s, TelegramLink link, bool on) =>
      _setFlag(s, link, _modeKind, on);

  Future<bool> _isShopper(Session s, TelegramLink link) async =>
      await TelegramPending.db.findFirstRow(
        s,
        where: (p) =>
            p.telegramUserId.equals(link.telegramUserId) &
            p.kind.equals(_shopperKind),
      ) !=
      null;

  Future<void> _setShopper(Session s, TelegramLink link, bool on) =>
      _setFlag(s, link, _shopperKind, on);

  Future<void> _setFlag(
    Session s,
    TelegramLink link,
    String kind,
    bool on,
  ) async {
    await TelegramPending.db.deleteWhere(
      s,
      where: (p) =>
          p.telegramUserId.equals(link.telegramUserId) & p.kind.equals(kind),
    );
    if (on) {
      await TelegramPending.db.insertRow(
        s,
        TelegramPending(
          telegramUserId: link.telegramUserId,
          kind: kind,
          data: jsonEncode({'familyId': link.familyId}),
          createdAt: now().toUtc(),
        ),
      );
    }
  }

  Future<TelegramPending> _newRow(
    Session s,
    TelegramLink link,
    Map<String, dynamic> data,
  ) => TelegramPending.db.insertRow(
    s,
    TelegramPending(
      telegramUserId: link.telegramUserId,
      kind: listKind,
      data: jsonEncode(data),
      createdAt: now().toUtc(),
    ),
  );

  Map<String, String> _button(String text, TelegramPending row, String c) => {
    'text': text.length > 60 ? '${text.substring(0, 59)}…' : text,
    'callback_data': 'p:${row.id}:$c',
  };

  Future<void> _send(int chatId, String text) =>
      api.call('sendMessage', {'chat_id': chatId, 'text': text});
}
