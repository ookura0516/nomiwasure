import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants.dart';
import '../main.dart';
import '../providers/app_provider.dart';
import '../theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _busy = false;

  Future<void> _finish() async {
    setState(() => _busy = true);
    // 通知許可をお願いする（拒否されてもアプリは使える）。
    await context.read<AppProvider>().requestNotificationPermission();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PrefKeys.onboardingDone, true);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const RootShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppTheme.seed.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: const Icon(Icons.medication_liquid_rounded,
                    size: 52, color: AppTheme.seed),
              ),
              const SizedBox(height: 24),
              const Text('のみわすれゼロ',
                  style:
                      TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text('飲み忘れを、ゼロに。',
                  style: TextStyle(fontSize: 15, color: Colors.black54)),
              const SizedBox(height: 36),
              const _Feature(
                  icon: Icons.notifications_active_rounded,
                  title: '時間になったらお知らせ',
                  body: '飲む時刻を登録すると、毎日その時間に通知でお知らせします。'),
              const _Feature(
                  icon: Icons.calendar_month_rounded,
                  title: '飲んだ記録をカレンダーで',
                  body: '「飲んだ」を記録すると、カレンダーで一目で振り返れます。'),
              const _Feature(
                  icon: Icons.inventory_2_rounded,
                  title: '残量を管理',
                  body: '残りが少なくなったら通知。受診・購入のタイミングを逃しません。'),
              const _Feature(
                  icon: Icons.favorite_rounded,
                  title: '家族へ服薬報告',
                  body: '飲み終えたことを、離れて暮らすご家族にメッセージで共有できます。'),
              const Spacer(),
              const Text(
                'データはすべてこの端末内にのみ保存されます。サーバーへの送信はありません。',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.black45),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _busy ? null : _finish,
                  child: _busy
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('はじめる'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  const _Feature(
      {required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.seed, size: 26),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(body,
                    style: const TextStyle(
                        fontSize: 13, color: Colors.black54, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
