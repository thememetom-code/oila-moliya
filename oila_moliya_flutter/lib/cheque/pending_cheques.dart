// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../ui/catalog.dart';
import '../ui/entry_sheet.dart';
import 'cheque.dart';
import 'cheque_screen.dart';

/// On Home: cheques scanned with no internet, still to be filled in.
class PendingChequesBanner extends StatelessWidget {
  const PendingChequesBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final db = Catalog.of(context).db;
    final scheme = Theme.of(context).colorScheme;
    return StreamBuilder<List<ChequeQr>>(
      stream: db.watchPendingCheques(),
      builder: (context, snap) {
        final pending = snap.data ?? const <ChequeQr>[];
        if (pending.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            key: const Key('pending-cheques-banner'),
            color: scheme.secondaryContainer,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PendingChequesScreen()),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      Icons.receipt_long_rounded,
                      color: scheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${pending.length} ta chek toʻldirilmagan',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: scheme.onSecondaryContainer,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The cheques kept for later: tap one to read it now and fill the entry.
class PendingChequesScreen extends StatelessWidget {
  const PendingChequesScreen({super.key});

  Future<void> _fill(BuildContext context, ChequeQr qr) async {
    final outcome = await scanCheque(context, qr: qr);
    if (outcome == null || outcome.later || !context.mounted) return;
    await showEntrySheet(context, cheque: outcome);
  }

  @override
  Widget build(BuildContext context) {
    final db = Catalog.of(context).db;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Toʻldirilmagan cheklar')),
      body: StreamBuilder<List<ChequeQr>>(
        stream: db.watchPendingCheques(),
        builder: (context, snap) {
          final pending = snap.data ?? const <ChequeQr>[];
          if (pending.isEmpty) {
            return const Center(child: Text('Hamma cheklar toʻldirilgan.'));
          }
          return ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Text(
                  'Chekni bosing: ilova uni soliq saytidan oʻqiydi, siz '
                  'toifani tanlab saqlaysiz.',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
              for (final qr in pending)
                ListTile(
                  key: ValueKey('pending-cheque-${qr.key}'),
                  leading: const Icon(Icons.receipt_long_rounded),
                  title: Text('Chek № ${qr.receipt}'),
                  subtitle: Text(
                    qr.dateTime == null
                        ? qr.terminal
                        : DateFormat('d-MMMM y, HH:mm', 'uz').format(
                            qr.dateTime!,
                          ),
                  ),
                  trailing: IconButton(
                    tooltip: 'Olib tashlash',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => db.removePendingCheque(qr.key),
                  ),
                  onTap: () => _fill(context, qr),
                ),
            ],
          );
        },
      ),
    );
  }
}
