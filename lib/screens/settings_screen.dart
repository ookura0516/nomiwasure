import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../db/database_helper.dart';
import '../providers/app_provider.dart';
import '../rewards/rewards_settings_items.dart';
import '../services/db_backup_service.dart';
import '../services/snooze_settings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'about_screen.dart';
import 'package:ookura_compat/ookura_compat.dart';

/// 服薬データ（薬・服薬時刻・服用履歴）の JSON バックアップ/復元。
/// 写真はファイルパス保存のため本体は含まれない。
final _backupService = DbBackupService(
  appId: 'nomiwasure',
  tables: ['medicines', 'reminder_times', 'intake_logs'],
  openDb: () => DatabaseHelper.instance.database,
);

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            const NoticeBanner(),
            const SectionLabel('ごほうび・振り返り'),
            Card(
              child: Column(
                children: [
                  for (final tile in rewardsSettingsItems()) tile,
                ],
              ),
            ),
            const SectionLabel('家族への見守り報告'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '服用する方の呼び名を設定すると、「今日」画面に\n服薬状況をご家族へ共有するボタンが表示されます。',
                      style: TextStyle(
                          fontSize: 13, color: Colors.black54, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    _FamilyNameField(
                      initial: provider.familyName,
                      onSaved: provider.setFamilyName,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '※ 報告は、LINE・メッセージ・メールなどお使いのアプリを選んで送る方式です（自動送信ではありません）。',
                      style: TextStyle(fontSize: 11, color: Colors.black38),
                    ),
                  ],
                ),
              ),
            ),
            const SectionLabel('通知'),
            Card(
              child: ListTile(
                leading: const Icon(Icons.notifications_active_outlined,
                    color: AppTheme.seed),
                title: const Text('通知を許可する'),
                subtitle: const Text('服薬時刻・残量のお知らせに必要です'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final granted =
                      await provider.requestNotificationPermission();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(granted
                            ? '通知が許可されました'
                            : '通知は許可されていません。端末の設定から変更できます。')));
                  }
                },
              ),
            ),
            Card(
              child: Column(children: [
                SwitchListTile(
                  secondary: const Icon(Icons.alarm_on_outlined,
                      color: AppTheme.seed),
                  title: const Text('飲むまで再通知する'),
                  subtitle: const Text('記録が付くまで、時間をおいてもう一度お知らせします'),
                  value: provider.snooze.enabled,
                  onChanged: (v) =>
                      provider.setSnooze(provider.snooze.copyWith(enabled: v)),
                ),
                if (provider.snooze.enabled) ...[
                  const Divider(height: 1),
                  ListTile(
                    title: const Text('再通知の間隔'),
                    trailing: DropdownButton<int>(
                      value: provider.snooze.intervalMinutes,
                      items: [
                        for (final m in SnoozeSettings.intervalChoices)
                          DropdownMenuItem(value: m, child: Text('$m分後')),
                      ],
                      onChanged: (v) => v == null
                          ? null
                          : provider.setSnooze(
                              provider.snooze.copyWith(intervalMinutes: v)),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: const Text('再通知の回数'),
                    trailing: DropdownButton<int>(
                      value: provider.snooze.repeatCount,
                      items: [
                        for (final c in SnoozeSettings.repeatChoices)
                          DropdownMenuItem(value: c, child: Text('$c回まで')),
                      ],
                      onChanged: (v) => v == null
                          ? null
                          : provider.setSnooze(
                              provider.snooze.copyWith(repeatCount: v)),
                    ),
                  ),
                ],
              ]),
            ),
            const SectionLabel('データ'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading:
                        const Icon(Icons.ios_share, color: AppTheme.seed),
                    title: const Text('バックアップを書き出す'),
                    subtitle: const Text('薬・服薬時刻・服用履歴を保存\n※写真は含まれません'),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _exportBackup(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.settings_backup_restore,
                        color: AppTheme.seed),
                    title: const Text('バックアップから復元'),
                    subtitle: const Text('現在のデータは上書きされます'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _importBackup(context),
                  ),
                ],
              ),
            ),
            const SectionLabel('このアプリについて'),
            Card(
              child: Column(
                children: [
                  const MoreAppsTile(),
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: const Text('アプリ情報・プライバシー'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const AboutScreen())),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                '⚠ 本アプリは服薬管理を補助するものです。\n用法・用量は必ず医師・薬剤師の指示に従ってください。',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.black45, height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportBackup(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _backupService.share();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('書き出しに失敗しました: $e')));
    }
  }

  Future<void> _importBackup(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('バックアップから復元'),
        content: const Text(
            '現在の薬・服薬時刻・服用履歴はすべて置き換えられます。よろしいですか？'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('キャンセル')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('復元する')),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<AppProvider>();
    try {
      final result = await _backupService.importViaPicker();
      if (result == null) return; // キャンセル
      await provider.load();
      messenger.showSnackBar(SnackBar(
          content: Text('${result.restoredRows}件のデータを復元しました')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('復元に失敗しました: $e')));
    }
  }
}

class _FamilyNameField extends StatefulWidget {
  final String initial;
  final ValueChanged<String> onSaved;
  const _FamilyNameField({required this.initial, required this.onSaved});

  @override
  State<_FamilyNameField> createState() => _FamilyNameFieldState();
}

class _FamilyNameFieldState extends State<_FamilyNameField> {
  late final TextEditingController _c =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _c,
            decoration: const InputDecoration(
              hintText: '例: おかあさん／私',
              isDense: true,
            ),
            onSubmitted: widget.onSaved,
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: () {
            widget.onSaved(_c.text.trim());
            FocusScope.of(context).unfocus();
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('保存しました')));
          },
          child: const Text('保存'),
        ),
      ],
    );
  }
}
