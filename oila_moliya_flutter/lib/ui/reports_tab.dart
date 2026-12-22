// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'empty_state.dart';

class ReportsTab extends StatelessWidget {
  const ReportsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.bar_chart_rounded,
      title: 'Hisobot uchun maʼlumot yoʻq',
      message:
          'Oylik daromad va xarajatlar, toifalar va oila aʼzolari boʻyicha hisobot shu yerda chiqadi.',
    );
  }
}
