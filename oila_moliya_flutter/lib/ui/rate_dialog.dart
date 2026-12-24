// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/database.dart';
import '../data/rates.dart';
import 'catalog.dart';

/// "Dekabr 2026".
String monthTitle(DateTime month) =>
    toBeginningOfSentenceCase(DateFormat('LLLL y', 'uz').format(month));

/// Types [currency]'s rate for a month (starting at [month]): how many of
/// the main currency one unit was worth. A month left empty uses the last
/// rate typed before it.
Future<void> showRateDialog(
  BuildContext context,
  Currency currency, {
  DateTime? month,
}) {
  final catalog = Catalog.of(context);
  final main = catalog.mainCurrency;
  if (main == null || main.id == currency.id) return Future.value();
  var shown = DateTime(
    (month ?? DateTime.now()).year,
    (month ?? DateTime.now()).month,
  );
  final field = TextEditingController();
  String? error;

  void fill() {
    final typed = catalog.rates.typedFor(currency.id, monthKey(shown));
    field.text = typed == null ? '' : showRate(typed.rate);
    error = null;
  }

  fill();
  return showDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        final key = monthKey(shown);
        final typed = catalog.rates.typedFor(currency.id, key);
        final used = catalog.rates.rateFor(currency.id, key);
        final thisMonth = DateTime(DateTime.now().year, DateTime.now().month);
        return AlertDialog(
          title: Text('${currency.name} kursi'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      key: const Key('rate-prev'),
                      tooltip: 'Oldingi oy',
                      icon: const Icon(Icons.chevron_left_rounded),
                      onPressed: () => setState(() {
                        shown = DateTime(shown.year, shown.month - 1);
                        fill();
                      }),
                    ),
                    Expanded(
                      child: Text(
                        monthTitle(shown),
                        key: const Key('rate-month'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      key: const Key('rate-next'),
                      tooltip: 'Keyingi oy',
                      icon: const Icon(Icons.chevron_right_rounded),
                      onPressed: shown.isBefore(thisMonth)
                          ? () => setState(() {
                              shown = DateTime(shown.year, shown.month + 1);
                              fill();
                            })
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('rate-field'),
                  controller: field,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: '1 ${currency.symbol} necha ${main.symbol}',
                    hintText: used == null
                        ? 'Masalan: 12 800'
                        : showRate(used.rate),
                    suffixText: main.symbol,
                    errorText: error,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  typed != null
                      ? 'Bu oy uchun kiritilgan kurs.'
                      : used != null
                      ? 'Bu oyga kurs kiritilmagan, '
                            '${monthTitle(_parseMonth(used.month)).toLowerCase()} '
                            'kursi olinadi.'
                      : 'Hali kurs kiritilmagan. Kiritilmagan oylar oxirgi '
                            'kiritilgan kursni oladi.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            if (typed != null)
              TextButton(
                onPressed: () async {
                  await catalog.db.deleteRate(currency.id, key);
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Olib tashlash'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Bekor qilish'),
            ),
            FilledButton(
              key: const Key('rate-save'),
              onPressed: () async {
                final rate = cleanRate(field.text);
                if (rate == null) {
                  setState(() => error = 'Musbat son kiriting');
                  return;
                }
                await catalog.db.saveRate(
                  currencyId: currency.id,
                  month: key,
                  rate: rate,
                  baseCurrencyId: main.id,
                );
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Saqlash'),
            ),
          ],
        );
      },
    ),
  );
}

DateTime _parseMonth(String key) {
  final parts = key.split('-');
  return DateTime(int.parse(parts[0]), int.parse(parts[1]));
}
