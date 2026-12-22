// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// The Add sheet. Entering amounts arrives in the next build stage.
Future<void> showAddSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Yangi amal',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Xarajat')),
                  ButtonSegment(value: 1, label: Text('Daromad')),
                  ButtonSegment(value: 2, label: Text('Oʻtkazma')),
                ],
                selected: const {0},
                onSelectionChanged: null,
              ),
              const SizedBox(height: 16),
              Text(
                'Summa kiritish keyingi bosqichda qoʻshiladi.',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    },
  );
}
