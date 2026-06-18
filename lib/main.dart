import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/material.dart';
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
import 'screens/settings_screen.dart';
import 'screens/today_screen.dart';
import 'theme.dart';

/// ストア用スクリーンショット・動作確認モード。
/// `--dart-define=SCREENSHOT_MODE=true` で ATT/広告などのダイアログをスキップ。
const bool kScreenshotMode = bool.fromEnvironment('SCREENSHOT_MODE');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // iOS の ATT は広告初期化より先に要求する。
  if (Platform.isIOS && !kScreenshotMode) {
    final status = await AppTrackingTransparency.trackingAuthorizationStatus;
    if (status == TrackingStatus.notDetermined) {
      await Future.delayed(const Duration(milliseconds: 200));
      await AppTrackingTransparency.requestTrackingAuthorization();
    }
  }

  await IapService.instance.initialize();
  if (!kScreenshotMode) {
    await AdService.instance.initialize();
  }

  final prefs = await SharedPreferences.getInstance();
  final onboardingDone = prefs.getBool(PrefKeys.onboardingDone) ?? false;
  runApp(NomiwasureApp(onboardingDone: onboardingDone));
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
