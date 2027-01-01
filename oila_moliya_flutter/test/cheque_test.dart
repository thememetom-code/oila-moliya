import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oila_moliya/cheque/cheque.dart';
import 'package:oila_moliya/data/database.dart';

/// A made-up cheque laid out as the tax site shows one.
const samplePage = '''
SOLIQ
mobile ilovasi
Yuklab olish
Savdo cheki/Sotuv
"NAMUNA FOOD" MAS`ULIYATI CHEKLANGAN JAMIYAT XORIJIY KORXONA
Toshkent shahri, Namuna koʻchasi, 1-uy 123456789
LG000000000001
Chek raqami: 1234
Onlayn NKM nomi: POS2k
SN: AFK-00000000-000000
13.11.2026 17:45:00
Soddalashtirilgan
Nomi\tSoni\tNarxi
Kartoshka 3kg\t1\t18,990.00
QQS qiymati\t2034.64
QQS foizi\t12 %
Tuxum 30 dona\t1\t49,800.00
QQS qiymati\t5335.71
Naqd pul\t0.00
Bank kartalari\t68,790.00
Jami to'lov\t68,790.00
Umumiy QQS qiymati\t7,370.35
''';

void main() {
  test('reads the QR link of a cheque', () {
    final qr = ChequeQr.parse(
      'https://ofd.soliq.uz/check?t=LG000000000001&r=1234&c=20261113174500&s=111122223333',
    )!;
    expect(qr.terminal, 'LG000000000001');
    expect(qr.receipt, '1234');
    expect(qr.key, 'LG000000000001/1234');
    expect(qr.dateTime, DateTime(2026, 11, 13, 17, 45));
    expect(
      ChequeQr.parse(
        'https://ofd.soliq.uz/epi?t=EZ000000000102&r=2121&c=20220929013159&s=1',
      )?.dateTime,
      DateTime(2022, 9, 29, 1, 31, 59),
    );
  });

  test('refuses QR codes that are not tax cheques', () {
    expect(ChequeQr.parse('https://example.com/check?t=1&r=2'), isNull);
    expect(ChequeQr.parse('https://soliq.uz.example.com/?t=1&r=2'), isNull);
    expect(ChequeQr.parse('http://ofd.soliq.uz/check?t=1&r=2'), isNull);
    expect(ChequeQr.parse('https://ofd.soliq.uz/check?t=1'), isNull);
    expect(ChequeQr.parse('4780094935452'), isNull);
    expect(ChequeQr.parse(null), isNull);
  });

  test('reads total, store and date from the page', () {
    final d = parseChequeText(samplePage)!;
    expect(d.total, 68790);
    expect(d.store, 'NAMUNA FOOD');
    expect(d.dateTime, DateTime(2026, 11, 13, 17, 45));
    expect(d.refund, isFalse);
  });

  test('total on its own line, other apostrophes, tiyin rounded', () {
    final d = parseChequeText(
      'Savdo cheki/Sotuv\nMAGAZIN MCHJ\nJami toʻlov\n197,711.50\n',
    )!;
    expect(d.total, 197712);
    expect(d.store, 'MAGAZIN');
    expect(parseChequeText('Jami to’lov 1 250 000.00')!.total, 1250000);
  });

  test('a page still loading has no total', () {
    expect(parseChequeText(''), isNull);
    expect(parseChequeText('SOLIQ\nYuklanmoqda...'), isNull);
    expect(parseChequeText('Savdo cheki/Sotuv\nJami to\'lov'), isNull);
  });

  test('a refund cheque is marked', () {
    final d = parseChequeText(
      'Qaytarish cheki\n"DOKON" MChJ\nJami to\'lov 5,000.00',
    )!;
    expect(d.refund, isTrue);
    expect(d.store, 'DOKON');
  });

  test('pending cheques are kept and leave once saved', () async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    final qr = ChequeQr.parse(
      'https://ofd.soliq.uz/check?t=LG1&r=7&c=20261113174500&s=1',
    )!;
    await db.addPendingCheque(qr);
    await db.addPendingCheque(qr);
    expect((await db.pendingCheques()).map((c) => c.key), ['LG1/7']);
    expect(await db.chequeSavedBefore(qr.key), isFalse);
    await db.markChequeSaved(qr.key);
    expect(await db.pendingCheques(), isEmpty);
    expect(await db.chequeSavedBefore(qr.key), isTrue);
    await db.close();
  });
}
