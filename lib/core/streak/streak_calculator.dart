/// 連続記録（ストリーク）の計算（横断テンプレート・純粋関数）。
///
/// 「日付の集合」から現在/最長の連続日数を導出する。永続化は不要で、
/// アプリが既に持つドメインの日付（記録日・服用日・お世話日など）を
/// そのまま渡すだけで使える。テスト容易（[now] を注入可能）。
class StreakCalculator {
  StreakCalculator._();

  /// 年月日だけの整数 yyyymmdd に正規化（時刻・タイムゾーン差を無視）。
  static int _ymd(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  static Set<int> _daySet(Iterable<DateTime> dates) =>
      {for (final d in dates) _ymd(d)};

  /// 現在の連続日数。今日に記録があれば今日起点、無ければ昨日起点で遡る。
  /// 今日も昨日も無ければ 0（ストリーク途切れ）。
  static int current(Iterable<DateTime> dates, {DateTime? now}) {
    final days = _daySet(dates);
    if (days.isEmpty) return 0;
    final today = now ?? DateTime.now();
    var cursor = DateTime(today.year, today.month, today.day);
    if (!days.contains(_ymd(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!days.contains(_ymd(cursor))) return 0; // 昨日も無ければ途切れ
    }
    var count = 0;
    while (days.contains(_ymd(cursor))) {
      count++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count;
  }

  /// 過去最長の連続日数。
  static int best(Iterable<DateTime> dates) {
    final days = _daySet(dates).toList()..sort();
    if (days.isEmpty) return 0;
    var best = 1;
    var run = 1;
    for (var i = 1; i < days.length; i++) {
      if (_isNextDay(days[i - 1], days[i])) {
        run++;
        if (run > best) best = run;
      } else {
        run = 1;
      }
    }
    return best;
  }

  /// 今日記録があるか。
  static bool activeToday(Iterable<DateTime> dates, {DateTime? now}) {
    final today = now ?? DateTime.now();
    return _daySet(dates).contains(_ymd(DateTime(today.year, today.month, today.day)));
  }

  // yyyymmdd 同士が暦日で連続しているか（月跨ぎ・年跨ぎも正しく判定）。
  static bool _isNextDay(int a, int b) {
    final da = DateTime(a ~/ 10000, (a ~/ 100) % 100, a % 100);
    final db = DateTime(b ~/ 10000, (b ~/ 100) % 100, b % 100);
    return db.difference(da).inDays == 1;
  }
}
