// 振り返りグラフ用のデータ整形（純粋関数・テスト対象）。
// ②ookura_charts の値オブジェクトへ IntakeLog を写す。DB問い合わせはしない。
// 服薬アプリなので「飲んだ（status=taken）」記録のみを数える（アドヒアランス）。
import 'package:ookura_charts/ookura_charts.dart';
import 'package:ookura_foundation/ookura_foundation.dart';

import '../models/models.dart';

/// IntakeLog の日付（date 文字列 "yyyy-MM-dd"）を DateTime に正規化。
/// 万一 date が空なら takenAt(epoch ms) にフォールバックする。
DateTime _logDay(IntakeLog log) {
  final s = log.date;
  final parsed = DateTime.tryParse(s);
  if (parsed != null) return parsed;
  return DateTime.fromMillisecondsSinceEpoch(log.takenAt);
}

/// 直近 [months] か月の月別「飲んだ回数」（古い→新しい）。BarChart 用。
/// status=taken の記録のみを数える。
List<BarDatum> monthlyTakenBars(
    List<IntakeLog> logs, DateTime now, int months) {
  final bars = <BarDatum>[];
  for (var i = months - 1; i >= 0; i--) {
    final m = DateTime(now.year, now.month - i, 1);
    final count = logs.where((l) {
      if (!l.isTaken) return false;
      final d = _logDay(l);
      return d.year == m.year && d.month == m.month;
    }).length;
    bars.add(BarDatum(label: '${m.month}月', value: count.toDouble()));
  }
  return bars;
}

/// 服用日 → その日の飲んだ回数（Heatmap の草。強度は 4 でクランプされる）。
/// status=taken の記録のみを積算する。
Map<LocalDay, int> takenDayIntensity(List<IntakeLog> logs) {
  final map = <LocalDay, int>{};
  for (final l in logs) {
    if (!l.isTaken) continue;
    final d = _logDay(l);
    final day = LocalDay(d.year, d.month, d.day);
    map[day] = (map[day] ?? 0) + 1;
  }
  return map;
}
