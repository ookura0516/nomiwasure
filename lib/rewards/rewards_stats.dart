// Pure, testable statistics for the cross-cutting rewards features
// (badges ④ / wrapped ⑥ / widget ⑨). No DB / no network / no medicine names.
import 'package:ookura_foundation/ookura_foundation.dart';

/// Rewards stats helpers derived purely from intake dates / logs.
///
/// The domain never exposes medicine names here — only counts and dates —
/// so the same helpers feed badges, the year-in-review and the home widget
/// without leaking sensitive medication details.
class RewardsStats {
  RewardsStats._();

  static int _ymd(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  /// Number of distinct calendar days in [dates] that fall within the trailing
  /// [windowDays] window ending today (inclusive). Used as an adherence proxy
  /// via coverage badges (e.g. "took medicine on every day this week").
  static int daysWithin(Iterable<DateTime> dates, int windowDays,
      {DateTime? now}) {
    if (windowDays <= 0) return 0;
    final today = now ?? DateTime.now();
    final end = DateTime(today.year, today.month, today.day);
    final start = end.subtract(Duration(days: windowDays - 1));
    final startYmd = _ymd(start);
    final endYmd = _ymd(end);
    final seen = <int>{};
    for (final d in dates) {
      final ymd = _ymd(DateTime(d.year, d.month, d.day));
      if (ymd >= startYmd && ymd <= endYmd) seen.add(ymd);
    }
    return seen.length;
  }

  /// Distinct calendar days present in [dates].
  static Set<LocalDay> distinctDays(Iterable<DateTime> dates) =>
      {for (final d in dates) LocalDay(d.year, d.month, d.day)};
}
