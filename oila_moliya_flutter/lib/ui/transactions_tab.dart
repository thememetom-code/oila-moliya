// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'empty_state.dart';

class TransactionsTab extends StatelessWidget {
  const TransactionsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.receipt_long_rounded,
      title: 'Hali amallar yoʻq',
      message:
          'Xarajat yoki daromad qoʻshish uchun pastdagi + tugmasini bosing.',
    );
  }
}
