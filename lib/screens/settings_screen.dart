import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../monetize/pro_upgrade_tile.dart';
import '../providers/app_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'about_screen.dart';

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
            const SectionLabel('Pro（広告非表示）'),
            const Card(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: ProUpgradeTile(accentColor: AppTheme.seed),
              ),
            ),
            const SectionLabel('このアプリについて'),
            Card(
              child: Column(
                children: [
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
