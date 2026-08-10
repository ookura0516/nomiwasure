
import 'package:flutter/material.dart';
import 'package:ookura_boot/ookura_boot.dart';
import 'gen/ookura_boot_config.g.dart';
import 'ookura/boot.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'constants.dart';
import 'monetize/ad_service.dart';
import 'monetize/banner_ad_widget.dart';
import 'monetize/iap_service.dart';
import 'providers/app_provider.dart';
import 'screens/calendar_screen.dart';
import 'screens/medicines_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/review_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/today_screen.dart';
import 'theme.dart';
import 'rewards/badge_sync.dart';
import 'package:ookura_applock/ookura_applock.dart';
import 'package:ookura_compat/ookura_compat.dart';

/// ストア用スクリーンショット・動作確認モード。
/// `--dart-define=SCREENSHOT_MODE=true` で広告の初期化をスキップ。
const bool kScreenshotMode = bool.fromEnvironment('SCREENSHOT_MODE');

void main() {
  // 安全起動（暫定形）。初期化の結果を runApp に渡しているため中身は動かせないが、
  // 例外は3経路で拾われ、20秒で画面が出なければエラー画面へ切り替わる。
  // 2回続けて初回フレームに届かなければ、DBを開かない救出画面で起動する。
  // 初期化をノンブロッキングにできたら ookuraGuardedMain へ移すこと。
  ookuraGuardedLegacyMain(
    config: kOokuraBootConfig,
    body: () async {
      WidgetsFlutterBinding.ensureInitialized();
      await bootOokura();
      // ④ badges: register bundled definitions to BadgeModule.
      registerNomiwasureBadges();
      try { await OokuraCore.instance.init(appId: 'nomiwasure'); } catch (_) {}

      await IapService.instance.initialize();
      if (!kScreenshotMode) {
        await AdService.instance.initialize();
      }

      final prefs = await SharedPreferences.getInstance();
      final onboardingDone = prefs.getBool(PrefKeys.onboardingDone) ?? false;
      runApp(NomiwasureApp(onboardingDone: onboardingDone));
    },
  );
}

class NomiwasureApp extends StatelessWidget {
  final bool onboardingDone;
  const NomiwasureApp({super.key, required this.onboardingDone});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppProvider()..load(),
      child: MaterialApp(
        title: 'のみわすれゼロ',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        locale: const Locale('ja'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ja'), Locale('en')],
        // ⑧ app lock: wrap the whole app with the lock gate.
        builder: (context, child) {
          final content = child ?? const SizedBox.shrink();
          final controller = AppLockModule.instance?.controller;
          if (controller == null) return content;
          return AppLockGate(controller: controller, child: content);
        },
        home: onboardingDone ? const RootShell() : const OnboardingScreen(),
      ),
    );
  }
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});
  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  static const _screens = [
    TodayScreen(),
    CalendarScreen(),
    ReviewScreen(),
    MedicinesScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    if (provider.loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      body: Column(
        children: [
          Expanded(child: IndexedStack(index: _index, children: _screens)),
          const BannerAdWidget(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.wb_sunny_outlined),
              selectedIcon: Icon(Icons.wb_sunny),
              label: '今日'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'カレンダー'),
          NavigationDestination(
              icon: Icon(Icons.insights_outlined),
              selectedIcon: Icon(Icons.insights),
              label: '振り返り'),
          NavigationDestination(
              icon: Icon(Icons.medication_outlined),
              selectedIcon: Icon(Icons.medication),
              label: 'おくすり'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: '設定'),
        ],
      ),
    );
  }
}
