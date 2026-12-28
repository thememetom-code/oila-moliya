// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_update.dart';

/// The banner on Home that offers a newer install file from the server.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key, required this.checker});

  final UpdateChecker checker;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AvailableUpdate?>(
      valueListenable: checker.available,
      builder: (context, update, _) {
        if (update == null) return const SizedBox.shrink();
        final scheme = Theme.of(context).colorScheme;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            key: const Key('update-banner'),
            color: scheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.system_update_rounded,
                        color: scheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Yangi versiya bor: ${update.version}',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Faylni yuklab oling va oʻrnating. '
                              'Amallaringiz oʻchmaydi.',
                              style: TextStyle(
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        key: const Key('update-later'),
                        onPressed: checker.dismiss,
                        child: const Text('Keyinroq'),
                      ),
                      const SizedBox(width: 4),
                      FilledButton.icon(
                        key: const Key('update-download'),
                        icon: const Icon(Icons.download_rounded),
                        label: const Text('Yuklab olish'),
                        onPressed: () => _download(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _download(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await launchUrl(
      Uri.parse(installFileUrl),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Brauzer ochilmadi. Faylni pul.en-ersi.uz/yuklab-olish '
            'manzilidan yuklab oling.',
          ),
        ),
      );
    }
  }
}
