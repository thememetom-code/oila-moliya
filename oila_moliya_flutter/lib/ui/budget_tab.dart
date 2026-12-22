// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'empty_state.dart';

class BudgetTab extends StatelessWidget {
  const BudgetTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.pie_chart_rounded,
      title: 'Byudjet hali belgilanmagan',
      message:
          'Har bir toifa uchun oylik chegara va jamgʻarma maqsadlari shu yerda boʻladi.',
    );
  }
}
