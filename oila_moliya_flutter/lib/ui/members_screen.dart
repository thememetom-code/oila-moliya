// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oila_moliya_client/oila_moliya_client.dart';

import '../sync/family_access.dart';
import '../sync/sync_service.dart';
import 'catalog.dart';
import 'family_setup_screen.dart';
import 'telegram_screen.dart';

/// Runs a change on the server and shows a message when it fails.
Future<bool> runFamilyChange(
  BuildContext context,
  Future<FamilyState> Function(EndpointFamily f) call,
) async {
  final sync = FamilyScope.syncOf(context);
  if (sync == null) return false;
  final messenger = ScaffoldMessenger.of(context);
  try {
    await sync.change(call);
    return true;
  } on Object catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(problemText(e))));
    return false;
  }
}

/// Oila aʼzolari: who is in the family, the invite code, and (for the owner
/// and admins) each member's permissions.
class MembersScreen extends StatelessWidget {
  const MembersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = FamilyScope.syncOf(context);
    final state = sync?.state;
    final access = FamilyScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    if (sync == null || state == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Oila aʼzolari')),
        body: const Center(child: Text('Oila hali sozlanmagan')),
      );
    }
    final code = state.inviteCode;
    return Scaffold(
      appBar: AppBar(title: const Text('Oila aʼzolari')),
      body: RefreshIndicator(
        onRefresh: sync.sync,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (code != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Taklif kodi',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Oila aʼzosi ilovani oʻrnatib, Google bilan kiradi va '
                        'shu kodni yozadi. U avval «Bola» boʻlib qoʻshiladi.',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 12),
                      SelectableText(
                        code,
                        key: const Key('invite-code'),
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 4,
                            ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            icon: const Icon(Icons.copy_rounded),
                            label: const Text('Nusxa olish'),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: code));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Kod nusxalandi'),
                                ),
                              );
                            },
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Yangi kod'),
                            onPressed: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Yangi kod yaratilsinmi?'),
                                  content: const Text(
                                    'Eski kod bilan endi hech kim qoʻshila '
                                    'olmaydi. Oilada borlar qoladi.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, false),
                                      child: const Text('Bekor qilish'),
                                    ),
                                    FilledButton(
                                      onPressed: () =>
                                          Navigator.pop(context, true),
                                      child: const Text('Yangi kod'),
                                    ),
                                  ],
                                ),
                              );
                              if (ok == true && context.mounted) {
                                await runFamilyChange(
                                  context,
                                  (f) => f.renewInviteCode(),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final m in state.members)
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: scheme.primaryContainer,
                        child: Text(
                          m.displayName.isEmpty
                              ? '?'
                              : m.displayName.characters.first.toUpperCase(),
                          style: TextStyle(color: scheme.onPrimaryContainer),
                        ),
                      ),
                      title: Text(
                        m.id == state.me.id
                            ? '${m.displayName} (siz)'
                            : m.displayName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        m.telegramOnly
                            ? '${presetName(m.preset)} · faqat Telegram'
                            : presetName(m.preset),
                      ),
                      trailing: access.canManageMembers || m.id == state.me.id
                          ? const Icon(Icons.chevron_right_rounded)
                          : null,
                      onTap: access.canManageMembers || m.id == state.me.id
                          ? () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => MemberScreen(memberId: m.id!),
                              ),
                            )
                          : null,
                    ),
                ],
              ),
            ),
            if (access.canManageMembers) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('add-telegram-member'),
                icon: const Icon(Icons.send_rounded, color: telegramBlue),
                label: const Text('Telegram orqali aʼzo qoʻshish'),
                onPressed: () async {
                  await addTelegramMember(context);
                  await sync.sync();
                },
              ),
            ],
            if (!access.isOwner) ...[
              const SizedBox(height: 24),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: scheme.error),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Oiladan chiqish'),
                onPressed: () => _leave(context, sync),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _leave(BuildContext context, SyncService sync) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Oiladan chiqasizmi?'),
        content: const Text(
          'Oilaning maʼlumotlari bu telefondan oʻchiriladi. Siz kiritgan '
          'amallar oilada qoladi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Bekor qilish'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Chiqish'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await sync.leave();
      navigator.popUntil((r) => r.isFirst);
    } on Object catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(problemText(e))));
    }
  }
}

const _levelNames = {
  Level.none: 'Koʻrmaydi',
  Level.view: 'Faqat koʻradi',
  Level.add: 'Koʻradi va qoʻshadi',
};

/// One member: their name, preset, switches and account access.
class MemberScreen extends StatelessWidget {
  const MemberScreen({super.key, required this.memberId});
  final int memberId;

  @override
  Widget build(BuildContext context) {
    final state = FamilyScope.syncOf(context)?.state;
    final access = FamilyScope.of(context);
    final catalog = Catalog.of(context);
    FamilyMember? member;
    for (final m in state?.members ?? const <FamilyMember>[]) {
      if (m.id == memberId) member = m;
    }
    if (state == null || member == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Bu aʼzo endi oilada emas')),
      );
    }
    final m = member;
    final isOwnerRow = m.preset == 'owner';
    final canChangeRights = access.canManageMembers && !isOwnerRow;
    final overrides = {
      for (final a in state.access)
        if (a.memberId == m.id) a.accountId: Level.parse(a.level),
    };

    Future<void> save(FamilyMember changed) =>
        runFamilyChange(context, (f) => f.updateMember(changed));

    Widget toggle(String title, bool value, FamilyMember Function(bool) set) =>
        SwitchListTile(
          title: Text(title),
          value: value,
          onChanged: canChangeRights ? (v) => save(set(v)) : null,
        );

    return Scaffold(
      appBar: AppBar(title: Text(m.displayName)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: ListTile(
              title: const Text('Ism'),
              subtitle: Text(m.displayName),
              trailing: const Icon(Icons.edit_rounded),
              onTap: () async {
                final controller = TextEditingController(text: m.displayName);
                final name = await showDialog<String>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Ism'),
                    content: TextField(
                      controller: controller,
                      autofocus: true,
                      textCapitalization: TextCapitalization.words,
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Bekor qilish'),
                      ),
                      FilledButton(
                        onPressed: () =>
                            Navigator.pop(context, controller.text),
                        child: const Text('Saqlash'),
                      ),
                    ],
                  ),
                );
                if (name != null && name.trim().isNotEmpty) {
                  await save(m.copyWith(displayName: name.trim()));
                }
              },
            ),
          ),
          if (m.telegramOnly && access.canManageMembers)
            Card(
              child: ListTile(
                leading: const Icon(Icons.send_rounded, color: telegramBlue),
                title: const Text('Faqat Telegram orqali'),
                subtitle: const Text(
                  'Ulash kodini olish yoki holatini koʻrish',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => telegramMemberCode(context, m),
              ),
            ),
          if (isOwnerRow)
            const Card(
              child: ListTile(
                leading: Icon(Icons.verified_user_rounded),
                title: Text('Oila egasi'),
                subtitle: Text('Hamma narsani koʻradi va boshqaradi'),
              ),
            )
          else ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 20, 4, 8),
              child: Text(
                'Tayyor ruxsatlar',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            SegmentedButton<String>(
              key: const Key('member-preset'),
              segments: const [
                ButtonSegment(value: 'admin', label: Text('Admin')),
                ButtonSegment(value: 'member', label: Text('Aʼzo')),
                ButtonSegment(value: 'child', label: Text('Bola')),
              ],
              emptySelectionAllowed: true,
              selected: {
                if (m.preset != 'custom') m.preset,
              },
              onSelectionChanged: canChangeRights
                  ? (s) {
                      if (s.isNotEmpty) save(m.copyWith(preset: s.first));
                    }
                  : null,
            ),
            if (m.preset == 'custom')
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
                child: Text('Ruxsatlar qoʻlda oʻzgartirilgan'),
              ),
            const SizedBox(height: 12),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  toggle(
                    'Hamma hisoblarni koʻradi',
                    m.seesAllAccounts,
                    (v) => m.copyWith(seesAllAccounts: v, preset: 'custom'),
                  ),
                  if (!m.seesAllAccounts)
                    ListTile(
                      title: const Text('Umumiy hisoblar'),
                      trailing: DropdownButton<Level>(
                        value: Level.parse(m.sharedAccountsLevel),
                        onChanged: canChangeRights
                            ? (v) => save(
                                m.copyWith(
                                  sharedAccountsLevel: v!.name,
                                  preset: 'custom',
                                ),
                              )
                            : null,
                        items: [
                          for (final l in Level.values)
                            DropdownMenuItem(
                              value: l,
                              child: Text(_levelNames[l]!),
                            ),
                        ],
                      ),
                    ),
                  toggle(
                    'Amal qoʻsha oladi',
                    m.canAddEntries,
                    (v) => m.copyWith(canAddEntries: v, preset: 'custom'),
                  ),
                  toggle(
                    'Boshqalarning amallarini oʻzgartira oladi',
                    m.canEditOthers,
                    (v) => m.copyWith(canEditOthers: v, preset: 'custom'),
                  ),
                  toggle(
                    'Hisob, toifa va valyutalarni boshqaradi',
                    m.canManageSetup,
                    (v) => m.copyWith(canManageSetup: v, preset: 'custom'),
                  ),
                  toggle(
                    'Aʼzolarni boshqaradi',
                    m.canManageMembers,
                    (v) => m.copyWith(canManageMembers: v, preset: 'custom'),
                  ),
                  toggle(
                    'Byudjet va maqsadlarni boshqaradi',
                    m.canManageBudgets,
                    (v) => m.copyWith(canManageBudgets: v, preset: 'custom'),
                  ),
                  toggle(
                    'Oilaning toʻliq hisobotini koʻradi',
                    m.canSeeFullReport,
                    (v) => m.copyWith(canSeeFullReport: v, preset: 'custom'),
                  ),
                ],
              ),
            ),
            if (!m.seesAllAccounts) ...[
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 20, 4, 8),
                child: Text(
                  'Hisoblar',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final a in catalog.accounts)
                      ListTile(
                        title: Text(a.account.name),
                        subtitle: Text(
                          _levelNames[FamilyAccess.levelOf(
                            m,
                            a.account,
                            overrides,
                          )]!,
                        ),
                        trailing: PopupMenuButton<String>(
                          enabled: canChangeRights,
                          icon: const Icon(Icons.tune_rounded),
                          onSelected: (level) => runFamilyChange(
                            context,
                            (f) => f.setAccountAccess(
                              m.id!,
                              a.account.id,
                              level,
                            ),
                          ),
                          itemBuilder: (_) => [
                            CheckedPopupMenuItem(
                              value: 'default',
                              checked: !overrides.containsKey(a.account.id),
                              child: const Text('Tayyor ruxsat boʻyicha'),
                            ),
                            for (final l in Level.values)
                              CheckedPopupMenuItem(
                                value: l.name,
                                checked: overrides[a.account.id] == l,
                                child: Text(_levelNames[l]!),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
            if (canChangeRights && m.id != state.me.id) ...[
              const SizedBox(height: 24),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                icon: const Icon(Icons.person_remove_rounded),
                label: const Text('Oiladan chiqarish'),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text('${m.displayName} oiladan chiqarilsinmi?'),
                      content: const Text(
                        'Uning kiritgan amallari oilada qoladi.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Bekor qilish'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Chiqarish'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true && context.mounted) {
                    final navigator = Navigator.of(context);
                    if (await runFamilyChange(
                      context,
                      (f) => f.removeMember(m.id!),
                    )) {
                      navigator.pop();
                    }
                  }
                },
              ),
            ],
          ],
        ],
      ),
    );
  }
}
