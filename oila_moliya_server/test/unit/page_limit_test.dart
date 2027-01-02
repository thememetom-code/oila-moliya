import 'package:oila_moliya_server/src/cheque/cheque_endpoint.dart';
import 'package:test/test.dart';

void main() {
  test('cheque pages are limited per person per ten minutes', () {
    final limit = PageReadLimit(perTenMinutes: 3);
    final t = DateTime.utc(2027, 1, 2, 10);
    expect(
      [for (var i = 0; i < 4; i++) limit.allow('a', t)],
      [
        true,
        true,
        true,
        false,
      ],
    );
    expect(limit.allow('b', t), isTrue);
    expect(limit.allow('a', t.add(const Duration(minutes: 11))), isTrue);
  });
}
