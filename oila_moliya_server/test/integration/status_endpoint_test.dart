import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given the status endpoint', (sessionBuilder, endpoints) {
    test('when checked then it reports a working database', () async {
      final status = await endpoints.status.check(sessionBuilder);
      expect(status.databaseOk, isTrue);
      expect(status.version, isNotEmpty);
    });
  });
}
