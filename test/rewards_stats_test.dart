// Pure-function unit tests for RewardsStats (badges ④ coverage / widget ⑨).
import 'package:flutter_test/flutter_test.dart';
import 'package:nomiwasure/rewards/rewards_stats.dart';

void main() {
  group('RewardsStats.daysWithin', () {
    final now = DateTime(2026, 7, 10); // fixed "today"

    test('counts distinct days inside the trailing window', () {
      final dates = [
        DateTime(2026, 7, 10),
        DateTime(2026, 7, 9),
        DateTime(2026, 7, 4), // 7 days ago (inclusive edge)
      ];
      expect(RewardsStats.daysWithin(dates, 7, now: now), 3);
    });

    test('excludes days older than the window', () {
      final dates = [
        DateTime(2026, 7, 10),
        DateTime(2026, 7, 3), // 8 days ago -> outside 7-day window
      ];
      expect(RewardsStats.daysWithin(dates, 7, now: now), 1);
    });

    test('deduplicates multiple records on the same day', () {
      final dates = [
        DateTime(2026, 7, 10, 8),
        DateTime(2026, 7, 10, 20),
        DateTime(2026, 7, 10, 22),
      ];
      expect(RewardsStats.daysWithin(dates, 7, now: now), 1);
    });

    test('returns 0 for empty input or non-positive window', () {
      expect(RewardsStats.daysWithin(const [], 7, now: now), 0);
      expect(RewardsStats.daysWithin([now], 0, now: now), 0);
    });
  });
}
