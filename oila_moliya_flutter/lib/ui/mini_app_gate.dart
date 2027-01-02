// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:oila_moliya_client/oila_moliya_client.dart';
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

import '../client.dart';
import '../telegram/telegram_web_app.dart';

/// The web build's sign-in, inside Telegram: whoever opened the Mini App
/// from the bot is signed in as the family member who linked that Telegram
/// account. Shows [child] once signed in.
class MiniAppGate extends StatefulWidget {
  const MiniAppGate({super.key, required this.child});

  final Widget child;

  @override
  State<MiniAppGate> createState() => _MiniAppGateState();
}

enum _Stage { working, ready, notLinked, failed, outsideTelegram }

class _MiniAppGateState extends State<MiniAppGate> {
  _Stage _stage = _Stage.working;
  String _message = '';

  @override
  void initState() {
    super.initState();
    if (!TelegramWebApp.inTelegram) {
      _stage = _Stage.outsideTelegram;
    } else {
      _signIn();
    }
  }

  Future<void> _signIn() async {
    setState(() => _stage = _Stage.working);
    final initData = TelegramWebApp.initData;
    try {
      if (client.auth.isAuthenticated) {
        // Still the same person? (One phone, two Telegram accounts.) A
        // sign-in the server no longer knows counts as someone else.
        var same = false;
        try {
          same = await client.miniApp.sameUser(initData);
        } on FamilyException {
          rethrow;
        } on Object {
          same = false;
        }
        if (same) {
          if (mounted) setState(() => _stage = _Stage.ready);
          return;
        }
        await client.auth.updateSignedInUser(null);
      }
      final success = await client.miniApp.signIn(initData);
      await client.auth.updateSignedInUser(success);
      if (mounted) setState(() => _stage = _Stage.ready);
    } on FamilyException catch (e) {
      if (!mounted) return;
      setState(() {
        _stage = e.reason == 'not_linked' || e.reason == 'not_in_family'
            ? _Stage.notLinked
            : _Stage.failed;
        _message = e.message;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _stage = _Stage.failed;
        _message =
            'Serverga ulanib boʻlmadi. Internetni tekshirib, '
            'qaytadan urinib koʻring.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return switch (_stage) {
      _Stage.ready => widget.child,
      _Stage.working => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      _Stage.outsideTelegram => const _Note(
        key: Key('mini-app-outside'),
        icon: Icons.send_rounded,
        title: 'Telegram orqali oching',
        text:
            'Bu sahifa «Oila moliyasi» botidagi «Ilova» tugmasi bilan '
            'Telegram ichida ochiladi.',
      ),
      _Stage.notLinked => _Note(
        key: const Key('mini-app-not-linked'),
        icon: Icons.link_rounded,
        title: 'Avval Telegram’ni ulang',
        text:
            '$_message\n\n'
            'Ilovada Menyu › Telegram › Ulash ni bosing va botga kelgan kodni '
            'yuboring. Telegram orqali qoʻshilgan aʼzo kodni oila adminidan '
            'oladi.',
        onRetry: _signIn,
      ),
      _Stage.failed => _Note(
        key: const Key('mini-app-failed'),
        icon: Icons.cloud_off_rounded,
        title: 'Kirib boʻlmadi',
        text: _message,
        onRetry: _signIn,
      ),
    };
  }
}

class _Note extends StatelessWidget {
  const _Note({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(icon, size: 40, color: scheme.onPrimaryContainer),
                ),
                const SizedBox(height: 24),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Qaytadan urinish'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
