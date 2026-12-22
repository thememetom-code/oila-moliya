// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oila_moliya/ui/empty_state.dart';
import 'package:oila_moliya/ui/transactions_tab.dart';

void main() {
  testWidgets('Transactions tab shows the Uzbek empty state', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TransactionsTab())),
    );
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('Hali amallar yoʻq'), findsOneWidget);
  });
}
