import 'package:oila_moliya_server/src/telegram/quick_entry.dart';
import 'package:test/test.dart';

void main() {
  test('reads the usual ways of typing an amount', () {
    expect(parseQuickEntry('50000 bozor')!.amount, 50000);
    expect(parseQuickEntry('50 000 bozor')!.amount, 50000);
    expect(parseQuickEntry('50k taksi')!.amount, 50000);
    expect(parseQuickEntry('50 ming taksi')!.amount, 50000);
    expect(parseQuickEntry('1,2 mln ijara')!.amount, 1200000);
    expect(parseQuickEntry('1.5mln ijara')!.amount, 1500000);
    expect(parseQuickEntry('1 200 000 ijara')!.amount, 1200000);
    expect(parseQuickEntry('50.000 non')!.amount, 50000);
    expect(parseQuickEntry('bozor 50000')!.amount, 50000);
  });

  test('knows income, dollars, yesterday and the words', () {
    final q = parseQuickEntry('+3 mln maosh')!;
    expect(q.type, 'income');
    expect(q.words, ['maosh']);
    final d = parseQuickEntry(r'$20 kiyim kecha')!;
    expect(d.amount, 20);
    expect(d.currencyHint, 'USD');
    expect(d.daysAgo, 1);
    expect(d.words, ['kiyim']);
    expect(parseQuickEntry('12.50\$ kofe')!.amount, 12.5);
    expect(parseQuickEntry("50000 so'm Bozor")!.words, ['bozor']);
    expect(parseQuickEntry('50000 Oʻquv')!.words, ["o'quv"]);
  });

  test('reads a transfer between two accounts', () {
    final t = parseQuickEntry('naqd > karta 500000')!;
    expect(t.type, 'transfer');
    expect(t.fromWords, ['naqd']);
    expect(t.toWords, ['karta']);
    expect(t.amount, 500000);
    expect(parseQuickEntry('karta→naqd 100k')!.toWords, ['naqd']);
  });

  test('is not fooled by text with no amount', () {
    expect(parseQuickEntry('salom'), isNull);
    expect(parseQuickEntry('/start'), isNull);
    expect(parseQuickEntry('0 bozor'), isNull);
    expect(parseQuickEntry('naqd > 500000'), isNull);
  });
}
