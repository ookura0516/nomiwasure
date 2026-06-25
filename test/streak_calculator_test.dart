import 'package:flutter_test/flutter_test.dart';
import 'package:nomiwasure/core/streak/streak_calculator.dart';

void main() {
  final now = DateTime(2026, 6, 22, 15, 0);
  DateTime daysAgo(int n) => DateTime(2026, 6, 22).subtract(Duration(days: n));

  group('current', () {
    test('空なら0', () {
      expect(StreakCalculator.current([], now: now), 0);
    });

    test('今日含む連続3日は3', () {
      final dates = [daysAgo(0), daysAgo(1), daysAgo(2)];
      expect(StreakCalculator.current(dates, now: now), 3);
    });

    test('昨日まで連続でも今日があれば継続起点は今日', () {
      final dates = [daysAgo(1), daysAgo(2)];
      // 今日は無いが昨日起点で2日継続中
      expect(StreakCalculator.current(dates, now: now), 2);
    });

    test('今日も昨日も無ければ途切れて0', () {
      final dates = [daysAgo(2), daysAgo(3)];
      expect(StreakCalculator.current(dates, now: now), 0);
    });

    test('同日複数記録は1日として数える', () {
      final dates = [daysAgo(0), daysAgo(0), daysAgo(1)];
      expect(StreakCalculator.current(dates, now: now), 2);
    });
  });

  group('best', () {
    test('最長の連続を返す（月跨ぎ含む）', () {
      final dates = [
        DateTime(2026, 5, 30), DateTime(2026, 5, 31),
        DateTime(2026, 6, 1), DateTime(2026, 6, 2), // 4連続(5/30-6/2)
        DateTime(2026, 6, 10), // 単発
      ];
      expect(StreakCalculator.best(dates), 4);
    });

    test('空なら0', () {
      expect(StreakCalculator.best([]), 0);
    });
  });

  test('activeToday', () {
    expect(StreakCalculator.activeToday([daysAgo(0)], now: now), true);
    expect(StreakCalculator.activeToday([daysAgo(1)], now: now), false);
  });
}
