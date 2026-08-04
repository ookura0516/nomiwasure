import 'package:flutter_test/flutter_test.dart';
import 'package:ookura_foundation/ookura_foundation.dart';
import 'package:nomiwasure/data/intake_chart_data.dart';
import 'package:nomiwasure/models/models.dart';

IntakeLog _log(DateTime at, {String status = 'taken'}) => IntakeLog(
      id: at.toIso8601String() + status,
      medicineId: 'm1',
      takenAt: at.millisecondsSinceEpoch,
      date:
          '${at.year.toString().padLeft(4, '0')}-${at.month.toString().padLeft(2, '0')}-${at.day.toString().padLeft(2, '0')}',
      status: status,
    );

void main() {
  final now = DateTime(2026, 7, 8);

  group('monthlyTakenBars', () {
    test('直近6か月・月別回数・古い→新しい', () {
      final logs = [
        _log(DateTime(2026, 7, 1)),
        _log(DateTime(2026, 7, 5)),
        _log(DateTime(2026, 6, 2)),
        _log(DateTime(2026, 1, 9)), // 6か月外
      ];
      final bars = monthlyTakenBars(logs, now, 6);
      expect(bars.length, 6);
      expect(bars.last.label, '7月');
      expect(bars.last.value, 2); // 7月は2回
      expect(bars[bars.length - 2].value, 1); // 6月は1回
      expect(bars.first.label, '2月'); // 6か月前は2月（1月は範囲外）
    });

    test('skipped は数えない', () {
      final logs = [
        _log(DateTime(2026, 7, 1)),
        _log(DateTime(2026, 7, 2), status: 'skipped'),
      ];
      final bars = monthlyTakenBars(logs, now, 6);
      expect(bars.last.value, 1); // taken の1回のみ
    });

    test('空ログは全ゼロ', () {
      final bars = monthlyTakenBars([], now, 6);
      expect(bars.length, 6);
      expect(bars.every((b) => b.value == 0), isTrue);
    });
  });

  group('takenDayIntensity', () {
    test('同じ日は回数が積算される', () {
      final logs = [
        _log(DateTime(2026, 7, 8, 9)),
        _log(DateTime(2026, 7, 8, 20)), // 同日2回目
        _log(DateTime(2026, 7, 7, 12)),
      ];
      final m = takenDayIntensity(logs);
      expect(m[const LocalDay(2026, 7, 8)], 2);
      expect(m[const LocalDay(2026, 7, 7)], 1);
      expect(m.length, 2);
    });

    test('skipped は積算しない', () {
      final logs = [
        _log(DateTime(2026, 7, 8)),
        _log(DateTime(2026, 7, 8), status: 'skipped'),
      ];
      final m = takenDayIntensity(logs);
      expect(m[const LocalDay(2026, 7, 8)], 1);
    });

    test('空ログは空マップ', () => expect(takenDayIntensity([]), isEmpty));
  });
}
