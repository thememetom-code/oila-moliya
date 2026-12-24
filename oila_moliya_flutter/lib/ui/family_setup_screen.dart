// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:oila_moliya_client/oila_moliya_client.dart';

import '../sync/sync_service.dart';
import 'catalog.dart';
import 'shell.dart';

/// Opens the tabs once the phone is in a family, and the family setup
/// before that. In tests there is no server, so the tabs open at once.
class FamilyGate extends StatelessWidget {
  const FamilyGate({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = FamilyScope.syncOf(context);
    if (sync == null || sync.state != null) return const AppShell();
    return FamilySetupScreen(sync: sync);
  }
}

String problemText(Object e) {
  if (e is FamilyException) return e.message;
  return 'Serverga ulanib boʻlmadi. Internetni tekshirib qayta urinib koʻring.';
}

/// Create a family, or join one with an invite code.
class FamilySetupScreen extends StatefulWidget {
  const FamilySetupScreen({super.key, required this.sync});
  final SyncService sync;

  @override
  State<FamilySetupScreen> createState() => _FamilySetupScreenState();
}

enum _Mode { choose, create, join }

class _FamilySetupScreenState extends State<FamilySetupScreen> {
  _Mode _mode = _Mode.choose;
  bool _busy = false;
  bool _checking = true;
  String? _problem;
  FamilyState? _existing;
  final _familyName = TextEditingController();
  final _yourName = TextEditingController();
  final _code = TextEditingController();

  @override
  void initState() {
    super.initState();
    _checkExisting();
  }

  @override
  void dispose() {
    _familyName.dispose();
    _yourName.dispose();
    _code.dispose();
    super.dispose();
  }

  /// After a reinstall or on a second phone, the person may already be in a
  /// family.
  Future<void> _checkExisting() async {
    setState(() {
      _checking = true;
      _problem = null;
    });
    try {
      final s = await widget.sync.findExisting();
      if (mounted) setState(() => _existing = s);
    } on Object catch (e) {
      if (mounted) setState(() => _problem = problemText(e));
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  /// Joining empties the phone; asks first when it has entries.
  Future<bool> _confirmWipe() async {
    final count = await widget.sync.db.entryCount();
    if (count == 0 || !mounted) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bu telefondagi yozuvlar oʻchadi'),
        content: Text(
          'Bu telefonda $count ta amal bor. Oilaga qoʻshilganda ular '
          'oʻchiriladi va oilaning maʼlumotlari yuklanadi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Bekor qilish'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Davom etish'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await action();
    } on Object catch (e) {
      if (mounted) setState(() => _problem = problemText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _create() {
    if (_yourName.text.trim().isEmpty) {
      setState(() => _problem = 'Ismingizni yozing.');
      return;
    }
    _run(() => widget.sync.create(_familyName.text, _yourName.text));
  }

  Future<void> _join() async {
    if (_code.text.trim().isEmpty || _yourName.text.trim().isEmpty) {
      setState(() => _problem = 'Taklif kodi va ismingizni yozing.');
      return;
    }
    if (!await _confirmWipe()) return;
    await _run(() => widget.sync.join(_code.text, _yourName.text));
  }

  Future<void> _useExisting(FamilyState s) async {
    if (!await _confirmWipe()) return;
    await _run(() => widget.sync.attachExisting(s));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hasEntries = Catalog.of(context).accounts.isNotEmpty;

    Widget body;
    if (_checking) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_existing != null) {
      final s = _existing!;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Siz «${s.name}» oilasidasiz',
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'Oilaning maʼlumotlari shu telefonga yuklanadi.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _busy ? null : () => _useExisting(s),
            child: const Text('Davom etish'),
          ),
        ],
      );
    } else {
      body = switch (_mode) {
        _Mode.choose => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Oilangizni sozlang',
              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Oila aʼzolari har biri oʻz telefonida kiradi va umumiy '
              'hisoblarni koʻradi.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            _Choice(
              key: const Key('family-create'),
              icon: Icons.family_restroom_rounded,
              title: 'Yangi oila yaratish',
              subtitle: hasEntries
                  ? 'Bu telefondagi hisob va amallar oilaniki boʻladi'
                  : 'Siz oila egasi boʻlasiz',
              onTap: () => setState(() => _mode = _Mode.create),
            ),
            const SizedBox(height: 12),
            _Choice(
              key: const Key('family-join'),
              icon: Icons.group_add_rounded,
              title: 'Taklif kodi bilan qoʻshilish',
              subtitle: 'Kodni oila egasidan oling',
              onTap: () => setState(() => _mode = _Mode.join),
            ),
          ],
        ),
        _Mode.create => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Yangi oila',
              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _familyName,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Oila nomi',
                hintText: 'Masalan: Karimovlar oilasi',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _yourName,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Ismingiz'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : _create,
              child: const Text('Oilani yaratish'),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() => _mode = _Mode.choose),
              child: const Text('Orqaga'),
            ),
          ],
        ),
        _Mode.join => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Oilaga qoʻshilish',
              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Taklif kodi',
                hintText: 'Masalan: K7MP2Q',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _yourName,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Ismingiz'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : _join,
              child: const Text('Qoʻshilish'),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() => _mode = _Mode.choose),
              child: const Text('Orqaga'),
            ),
          ],
        ),
      };
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          children: [
            if (widget.sync.removedFromFamily)
              Card(
                color: scheme.errorContainer,
                child: const ListTile(
                  title: Text('Siz oiladan chiqarildingiz'),
                  subtitle: Text(
                    'Bu telefondagi oila maʼlumotlari oʻchirildi.',
                  ),
                ),
              ),
            body,
            if (_busy) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
            if (_problem != null) ...[
              const SizedBox(height: 16),
              Text(_problem!, style: TextStyle(color: scheme.error)),
              if (!_checking && _existing == null && _mode == _Mode.choose)
                TextButton(
                  onPressed: _checkExisting,
                  child: const Text('Qayta urinish'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 10,
        ),
        leading: CircleAvatar(
          backgroundColor: scheme.primaryContainer,
          child: Icon(icon, color: scheme.onPrimaryContainer),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
