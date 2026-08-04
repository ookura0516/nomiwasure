/// 「飲むまで再通知する」スヌーズの設定と、再通知IDの決め方。
///
/// 通知IDの生成だけは端末に触れないので、ここに純粋関数として置いてテストする。
class SnoozeSettings {
  const SnoozeSettings({
    this.enabled = true,
    this.intervalMinutes = 15,
    this.repeatCount = 3,
  });

  /// 再通知を出すか。
  final bool enabled;

  /// 何分おきに出すか。
  final int intervalMinutes;

  /// 最大何回まで出すか。
  final int repeatCount;

  static const intervalChoices = [10, 15, 30];
  static const repeatChoices = [1, 2, 3];

  /// 実際に出す回数（無効なら0）。
  int get effectiveRepeats => enabled ? repeatCount.clamp(0, maxRepeats) : 0;

  /// 予約IDの衝突を避けるための上限。
  static const int maxRepeats = 3;

  SnoozeSettings copyWith({
    bool? enabled,
    int? intervalMinutes,
    int? repeatCount,
  }) =>
      SnoozeSettings(
        enabled: enabled ?? this.enabled,
        intervalMinutes: intervalMinutes ?? this.intervalMinutes,
        repeatCount: repeatCount ?? this.repeatCount,
      );

  /// [k] 回目（1始まり）の再通知ID。本体の通知IDから決定的に導く。
  ///
  /// 元のIDに小さい数を足すだけだと別の薬のIDとぶつかり得るので、
  /// 上位ビットをずらしてから足す。
  static int snoozeIdFor(int baseNotificationId, int k) {
    assert(k >= 1 && k <= maxRepeats);
    return ((baseNotificationId ^ (0x5A5A5A * k)) & 0x7fffffff) | 1;
  }

  /// [baseNotificationId] に紐づく再通知IDをすべて返す。
  static List<int> allSnoozeIds(int baseNotificationId) =>
      [for (var k = 1; k <= maxRepeats; k++) snoozeIdFor(baseNotificationId, k)];

  /// [k] 回目の再通知が出る時刻（本体の時刻から）。
  DateTime snoozeTimeFor(DateTime base, int k) =>
      base.add(Duration(minutes: intervalMinutes * k));
}
