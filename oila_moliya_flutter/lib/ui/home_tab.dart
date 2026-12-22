// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:oila_moliya_client/oila_moliya_client.dart';

import '../client.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late Future<ServerStatus> _status;

  @override
  void initState() {
    super.initState();
    _status = client.status.check();
  }

  Future<void> _refresh() async {
    setState(() => _status = client.status.check());
    try {
      await _status;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final today = DateFormat('d-MMMM, EEEE', 'uz').format(DateTime.now());
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          Text(today, style: TextStyle(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 12),
          Card(
            color: scheme.primary,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Jami pul',
                    style: TextStyle(
                      color: scheme.onPrimary.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '0 soʻm',
                    style: TextStyle(
                      color: scheme.onPrimary,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Hisoblar keyingi bosqichda qoʻshiladi',
                    style: TextStyle(
                      color: scheme.onPrimary.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: FutureBuilder<ServerStatus>(
              future: _status,
              builder: (context, snapshot) {
                final IconData icon;
                final Color color;
                final String title;
                final String subtitle;
                if (snapshot.connectionState != ConnectionState.done) {
                  icon = Icons.sync_rounded;
                  color = scheme.onSurfaceVariant;
                  title = 'Server tekshirilmoqda…';
                  subtitle = 'pul.en-ersi.uz';
                } else if (snapshot.hasError) {
                  icon = Icons.cloud_off_rounded;
                  color = scheme.error;
                  title = 'Serverga ulanib boʻlmadi';
                  subtitle = 'Internetni tekshirib, pastga torting';
                } else {
                  final s = snapshot.data!;
                  icon = s.databaseOk
                      ? Icons.cloud_done_rounded
                      : Icons.cloud_off_rounded;
                  color = s.databaseOk ? scheme.primary : scheme.error;
                  title = s.databaseOk
                      ? 'Server ishlayapti'
                      : 'Server maʼlumotlar bazasi javob bermayapti';
                  subtitle = 'Server versiyasi ${s.version}';
                }
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  leading: Icon(icon, color: color, size: 32),
                  title: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(subtitle),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
