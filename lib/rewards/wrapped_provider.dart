// Year-in-review Wrapped (⑥) data provider — builds WrappedData purely from
// local intake logs (no DB / no network / testable). Medical neutrality: only
// counts, days and months are surfaced — never a medicine name.
import 'package:ookura_wrapped/ookura_wrapped.dart';

import '../models/models.dart';
import 'rewards_stats.dart';

class NomiwasureWrappedProvider extends WrappedProvider {
  NomiwasureWrappedProvider({required this.logs});

  final List<IntakeLog> logs;

  @override
  WrappedData? collect(int year) {
    final taken = logs
        .where((l) => l.isTaken && _yearOf(l) == year)
        .toList(growable: false);
    if (taken.isEmpty) return null;

    final dates = taken.map(_dateOf).toList(growable: false);
    final grass = RewardsStats.distinctDays(dates);

    // Monthly intake-day counts (top 5), medicine-agnostic.
    final daysByMonth = <int, Set<int>>{};
    for (final d in dates) {
      daysByMonth
          .putIfAbsent(d.month, () => <int>{})
          .add(d.year * 10000 + d.month * 100 + d.day);
    }
    final rankedMonths = daysByMonth.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    final top5 = rankedMonths
        .take(5)
        .map((e) => WrappedStat('${e.key}月', e.value.length))
        .toList(growable: false);

    final busiestMonth = rankedMonths.first.key;

    return WrappedData(
      year: year,
      headline: WrappedStat('服薬した日数', grass.length),
      top5: top5,
      grass: grass,
      fact: '今年は$busiestMonth月にいちばん多く記録しました。'
          '${taken.length}回の服薬をコツコツ続けた1年。',
      totalCount: taken.length,
    );
  }

  int _yearOf(IntakeLog l) => _dateOf(l).year;

  DateTime _dateOf(IntakeLog l) {
    final p = l.date.split('-').map(int.parse).toList();
    return DateTime(p[0], p[1], p[2]);
  }
}
