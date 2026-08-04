// のみわすれゼロ-specific settings tiles injected into SettingsScreen:
// ④ badges entry, ⑥ year-in-review (Wrapped), ⑧ app lock toggle.
import 'package:flutter/material.dart';
import 'package:ookura_applock/ookura_applock.dart';
import 'package:ookura_compat/ookura_compat.dart';
import 'package:ookura_sharecard/ookura_sharecard.dart';
import 'package:ookura_wrapped/ookura_wrapped.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import 'badges_screen.dart';
import 'wrapped_provider.dart';

/// Tiles for the "ごほうび・振り返り" section of settings.
List<Widget> rewardsSettingsItems() => const [
      _BadgesTile(), // ④ badges
      _WrappedTile(), // ⑥ year-in-review
      _AppLockTile(), // ⑧ app lock
    ];

/// ④ Entry into the badges list.
class _BadgesTile extends StatelessWidget {
  const _BadgesTile();

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.emoji_events_outlined),
      title: const Text('称号'),
      subtitle: const Text('服薬を続けて称号を集める'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const BadgesScreen()),
      ),
    );
  }
}

/// ⑥ Year-in-review (Wrapped). Gated by remote flag + data-minimum guard.
class _WrappedTile extends StatelessWidget {
  const _WrappedTile();

  @override
  Widget build(BuildContext context) {
    final year = DateTime.now().year;
    final logs = context.watch<AppProvider>().allLogs;
    final module = WrappedModule(
      provider: NomiwasureWrappedProvider(logs: logs),
      isEnabled: (y) =>
          OokuraCore.instance.flag('wrapped_$y', defaultValue: true),
      year: year,
      stampFor: (i) =>
          'wrapped_${year}_${i}_${DateTime.now().microsecondsSinceEpoch}',
    );
    if (!module.shouldShowEntry) return const SizedBox.shrink();

    return ListTile(
      leading: const Icon(Icons.celebration_outlined),
      title: Text('$year年のまとめ'),
      subtitle: const Text('今年の服薬をふりかえる'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => module.open(
        context,
        ShareCardTheme.fromColorScheme(Theme.of(context).colorScheme),
        const CardFooter(appName: 'のみわすれゼロ', hashtag: '#のみわすれゼロ'),
      ),
    );
  }
}

/// ⑧ App lock (PIN + biometric) toggle.
class _AppLockTile extends StatelessWidget {
  const _AppLockTile();

  @override
  Widget build(BuildContext context) {
    final controller = AppLockModule.instance?.controller;
    if (controller == null) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => SwitchListTile(
        secondary: const Icon(Icons.lock_outline),
        title: const Text('アプリロック'),
        subtitle: const Text('起動・復帰時に PIN / 生体認証で保護（服薬・健康情報の保護に）'),
        value: controller.isEnabled,
        onChanged: (on) async {
          if (on) {
            final pin = await _promptPin(context);
            if (pin != null && PinHasher.isValidPin(pin)) {
              await controller.setPin(pin);
            }
          } else {
            await controller.disableLock();
          }
        },
      ),
    );
  }

  Future<String?> _promptPin(BuildContext context) async {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新しいPIN（4〜6桁）'),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          decoration: const InputDecoration(hintText: 'PIN'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('キャンセル')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text),
              child: const Text('設定')),
        ],
      ),
    );
  }
}
