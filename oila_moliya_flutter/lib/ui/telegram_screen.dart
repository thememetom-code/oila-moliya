import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oila_moliya_client/oila_moliya_client.dart';
import 'package:url_launcher/url_launcher.dart';

import '../client.dart';
import 'icons.dart';

/// Telegram blue, for the menu line and this screen.
const telegramBlue = Color(0xFF229ED9);

/// Loads the Telegram screen's state; tests replace it.
typedef TelegramCalls = ({
  Future<TelegramState> Function() status,
  Future<TelegramState> Function() newLinkCode,
  Future<TelegramState> Function() unlink,
});

TelegramCalls get _serverCalls => (
  status: client.telegram.status,
  newLinkCode: client.telegram.newLinkCode,
  unlink: client.telegram.unlink,
);

/// Menyu › Telegram: links this person's Telegram to the family bot with a
/// one-use code, and unlinks it.
class TelegramScreen extends StatefulWidget {
  const TelegramScreen({super.key, this.calls});

  final TelegramCalls? calls;

  @override
  State<TelegramScreen> createState() => _TelegramScreenState();
}

class _TelegramScreenState extends State<TelegramScreen>
    with WidgetsBindingObserver {
  TelegramCalls get _calls => widget.calls ?? _serverCalls;

  TelegramState? _state;
  String? _error;
  bool _busy = false;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    super.dispose();
  }

  /// Coming back from Telegram: the code may have been used.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _state?.code != null) {
      _refreshLink();
    }
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final s = await _calls.status();
      if (mounted) setState(() => _state = s);
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Checks whether the shown code was used, keeping the code on screen
  /// while it was not.
  Future<void> _refreshLink() async {
    try {
      final s = await _calls.status();
      if (!mounted) return;
      if (s.linked) {
        _tick?.cancel();
        setState(() => _state = s);
      }
    } catch (_) {
      // Offline for a moment: the next tick tries again.
    }
  }

  Future<void> _newCode() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final s = await _calls.newLinkCode();
      if (!mounted) return;
      setState(() => _state = s);
      _tick?.cancel();
      var n = 0;
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {});
        // Every 4 seconds, see whether the bot took the code.
        if (++n % 4 == 0) _refreshLink();
      });
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unlink() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Telegramni uzasizmi?'),
        content: const Text(
          'Bot sizga javob bermay qoʻyadi va eslatmalarni yubormaydi. '
          'Istalgan vaqtda qayta ulash mumkin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Bekor qilish'),
          ),
          FilledButton(
            key: const Key('telegram-unlink-yes'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Uzish'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    setState(() => _busy = true);
    try {
      final s = await _calls.unlink();
      if (mounted) setState(() => _state = s);
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _message(Object e) => e is FamilyException
      ? e.message
      : 'Serverga ulanib boʻlmadi. Internetni tekshiring.';

  Future<void> _open(String url) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Telegram ochilmadi. Kodni nusxalab, botga oʻzingiz yuboring.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _state;
    return Scaffold(
      appBar: AppBar(title: const Text('Telegram')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _header(context),
            const SizedBox(height: 16),
            if (_error != null) ...[
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: ListTile(
                  leading: const Icon(Icons.error_outline_rounded),
                  title: Text(_error!),
                  trailing: TextButton(
                    onPressed: _load,
                    child: const Text('Qayta'),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (s == null && _busy)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (s != null && s.linked)
              _linked(context, s)
            else if (s != null && !s.botReady)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.hourglass_empty_rounded),
                  title: Text('Bot hali ishga tushmagan'),
                  subtitle: Text(
                    'Server yangilangach, shu yerda ulash mumkin boʻladi.',
                  ),
                ),
              )
            else if (s != null)
              _notLinked(context, s),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            const IconBadge(
              icon: Icons.send_rounded,
              color: telegramBlue,
              size: 52,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Oila moliyasi boti',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Telegramdan yozuv qoʻshish, balans va eslatmalar. '
                    'Bot ilovadagi ruxsatlaringiz bilan ishlaydi.',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _notLinked(BuildContext context, TelegramState s) {
    final scheme = Theme.of(context).colorScheme;
    final code = s.code;
    final expires = s.codeExpiresAt;
    final left = expires?.difference(DateTime.now().toUtc());
    final live = code != null && left != null && !left.isNegative;
    if (!live) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Step(
            n: 1,
            text: '«Ulash» ni bosing: 10 daqiqa ishlaydigan kod chiqadi.',
          ),
          const _Step(
            n: 2,
            text:
                '«Telegramda ochish» ni bosing va botda «Start» ni bosing. '
                'Yoki kodni botga oʻzingiz yozing.',
          ),
          const _Step(n: 3, text: 'Tayyor: bot sizni oila aʼzosi deb taniydi.'),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('telegram-link'),
            onPressed: _busy ? null : _newCode,
            icon: const Icon(Icons.link_rounded),
            label: Text(code == null ? 'Ulash' : 'Yangi kod olish'),
          ),
          if (code != null) ...[
            const SizedBox(height: 8),
            Text(
              'Oldingi kodning muddati tugadi.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ],
        ],
      );
    }
    final mm = left.inMinutes;
    final ss = (left.inSeconds % 60).toString().padLeft(2, '0');
    final spaced = '${code.substring(0, 3)} ${code.substring(3)}';
    final bot = s.botUsername;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Column(
              children: [
                Text(
                  'Ulash kodi',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                SelectableText(
                  spaced,
                  key: const Key('telegram-code'),
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$mm:$ss dan keyin eskiradi',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (bot != null)
          FilledButton.icon(
            key: const Key('telegram-open'),
            style: FilledButton.styleFrom(backgroundColor: telegramBlue),
            onPressed: () => _open('https://t.me/$bot?start=$code'),
            icon: const Icon(Icons.send_rounded),
            label: const Text('Telegramda ochish'),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: code));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  bot == null
                      ? 'Kod nusxalandi'
                      : 'Kod nusxalandi. Uni @$bot ga yuboring.',
                ),
              ),
            );
          },
          icon: const Icon(Icons.copy_rounded),
          label: const Text('Kodni nusxalash'),
        ),
        const SizedBox(height: 12),
        Text(
          bot == null
              ? 'Kodni botga yuboring.'
              : 'Bot: @$bot. Ulangach, bu oyna oʻzi yangilanadi.',
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _linked(BuildContext context, TelegramState s) {
    final scheme = Theme.of(context).colorScheme;
    final bot = s.botUsername;
    final at = s.linkedAt?.toLocal();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 8,
            ),
            leading: Icon(
              Icons.check_circle_rounded,
              color: scheme.primary,
              size: 32,
            ),
            title: Text(
              'Ulangan: ${s.telegramName ?? 'Telegram'}',
              key: const Key('telegram-linked'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              at == null
                  ? 'Bot sizni taniydi'
                  : 'Ulangan sana: ${at.day.toString().padLeft(2, '0')}.'
                        '${at.month.toString().padLeft(2, '0')}.${at.year}',
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (bot != null)
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: telegramBlue),
            onPressed: () => _open('https://t.me/$bot'),
            icon: const Icon(Icons.send_rounded),
            label: Text('@$bot ni ochish'),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('telegram-unlink'),
          style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
          onPressed: _busy ? null : _unlink,
          icon: const Icon(Icons.link_off_rounded),
          label: const Text('Telegramni uzish'),
        ),
        const SizedBox(height: 16),
        Text(
          'Hozir bot sizni taniydi va menyu koʻrsatadi. Yozuv qoʻshish, '
          'balans, hisobot va eslatmalar keyingi yangilanishlarda qoʻshiladi.',
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.text});

  final int n;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: telegramBlue.withValues(alpha: 0.15),
            child: Text(
              '$n',
              style: const TextStyle(
                color: telegramBlue,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(text, style: TextStyle(color: scheme.onSurface)),
            ),
          ),
        ],
      ),
    );
  }
}

/// The menu's line under "Telegram".
String telegramMenuLine() => 'Botni ulash · tez yozuv va eslatmalar';
