import 'dart:convert';

import 'package:serverpod/serverpod.dart';

import '../family/permissions.dart';
import '../generated/protocol.dart';
import '../sync/sync_endpoint.dart';
import 'telegram_alerts.dart';
import 'telegram_api.dart';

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

/// One item on the family's list, as the bot shows it.
class ShopItem {
  ShopItem(this.id, this.data);

  final String id;
  final Map<String, dynamic> data;

  String get name => data['name'] as String? ?? '';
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
  ShoppingFlow(this.api, this.now);

  final TelegramApi api;
  final DateTime Function() now;

  static const btnShopping = '🛒 Bozorlik';
  static const _modeKind = 'shopmode';
  static const _shopperKind = 'shopper';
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
    if (text.isEmpty || text.startsWith('/') || isMenuButton) return false;
    if (!await _inMode(s, link)) return false;
    final names = splitShoppingText(text);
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
      return by == null ? i.name : '${i.name} · $by';
    }

    final b = StringBuffer('🛒 Bozorlik roʻyxati');
    if (items.isEmpty) {
      b.write('\n\nRoʻyxat boʻsh.');
    } else {
      if (left.isNotEmpty) {
        b.write('\n\nOlish kerak (${left.length}):');
        for (final i in left) {
          b.write('\n• ${line(i)}');
        }
      } else {
        b.write('\n\nHammasi olingan.');
      }
      if (ticked.isNotEmpty) {
        b.write('\n\nOlingan (${ticked.length}):');
        for (final i in ticked) {
          b.write('\n✓ ${i.name}');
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
        [_button('${i.checked ? '✅' : '⬜'} ${i.name}', row, 'i$index')],
      [
        shopping
            ? _button('🏠 Bozordan qaytdim', row, 'q')
            : _button('🛍 Bozordaman', row, 'b'),
        _button('✔️ Tayyor', row, 't'),
      ],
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

  Future<List<String>> _add(
    Session s,
    TelegramLink link,
    List<String> names,
  ) async {
    final t = now().toUtc();
    final changes = <SyncChange>[];
    for (final (i, name) in names.indexed) {
      // A microsecond apart, so items typed together keep their order.
      final at = t.add(Duration(microseconds: i));
      final id = const Uuid().v4();
      changes.add(
        SyncChange(
          kind: kindShopping,
          recordId: id,
          data: jsonEncode({
            'id': id,
            'name': name,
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
    }
    final r = await SyncEndpoint.pushAs(s, link.userId, changes);
    return [
      for (final (i, c) in changes.indexed)
        if (r.accepted.contains(c.recordId)) names[i],
    ];
  }

  /// Saves changed items as [link]'s member: (item, new data, deleted).
  Future<void> _push(
    Session s,
    TelegramLink link,
    List<(ShopItem, Map<String, dynamic>, bool)> changes,
  ) async {
    if (changes.isEmpty) return;
    final t = now().toUtc();
    await SyncEndpoint.pushAs(s, link.userId, [
      for (final (item, data, deleted) in changes)
        SyncChange(
          kind: kindShopping,
          recordId: item.id,
          data: jsonEncode({...data, 'updatedAt': t.millisecondsSinceEpoch}),
          deleted: deleted,
          updatedAt: t,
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
