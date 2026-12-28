// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:oila_moliya_client/oila_moliya_client.dart';

import '../client.dart';
import '../update/app_update.dart';

/// Ilova haqida: where the data is kept and whether the server answers.
class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  late Future<ServerStatus> _status = client.status.check();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Ilova haqida')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 8,
              ),
              leading: Icon(
                Icons.phone_android_rounded,
                color: scheme.primary,
                size: 32,
              ),
              title: const Text(
                'Amallar telefonda va oila serverida saqlanadi',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Internet boʻlmasa ham ishlaydi: yangi amallar telefonda '
                'kutib turadi va internet paydo boʻlganda serverga '
                'yuboriladi. Oila aʼzolari ruxsatiga qarab bir-birining '
                'amallarini koʻradi.',
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 8,
              ),
              leading: Icon(
                Icons.info_outline_rounded,
                color: scheme.primary,
                size: 32,
              ),
              title: Text(
                appVersion.isEmpty
                    ? 'Ilova versiyasi: sinov'
                    : 'Ilova versiyasi $appVersion ($appBuild)',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Yangi versiya chiqsa, Asosiy oynada xabar chiqadi.',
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
                  subtitle = 'Internetni tekshiring';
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
                  trailing: IconButton(
                    tooltip: 'Qayta tekshirish',
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: () =>
                        setState(() => _status = client.status.check()),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
