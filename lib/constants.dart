// アプリ全体で使う定数・SharedPreferences キー

class PrefKeys {
  static const onboardingDone = 'onboarding_done_v1';
  static const familyName = 'family_name_v1'; // 見守られる本人の呼び名（例: おかあさん）
  static const notifyOnComplete = 'notify_on_complete_v1';
  static const snoozeEnabled = 'snooze_enabled_v1';
  static const snoozeInterval = 'snooze_interval_v1';
  static const snoozeRepeat = 'snooze_repeat_v1';
}

/// よく使う服薬時刻のプリセット。
const List<String> kPresetTimes = ['08:00', '12:00', '19:00', '22:00'];

/// 残量の単位候補。
const List<String> kUnits = ['錠', '包', 'カプセル', 'mL', '滴', '回分', '枚'];
