import 'package:flutter_test/flutter_test.dart';
import 'package:nomiwasure/services/snooze_settings.dart';

void main() {
  group('effectiveRepeats', () {
    test('無効なら0回', () {
      const s = SnoozeSettings(enabled: false, repeatCount: 3);
      expect(s.effectiveRepeats, 0);
    });

    test('有効なら設定回数、上限で頭打ち', () {
      expect(const SnoozeSettings(repeatCount: 2).effectiveRepeats, 2);
      expect(const SnoozeSettings(repeatCount: 9).effectiveRepeats,
          SnoozeSettings.maxRepeats);
    });
  });

  group('snoozeIdFor', () {
    test('同じ入力なら同じID（予約の取り消しに必要）', () {
      expect(SnoozeSettings.snoozeIdFor(12345, 1),
          SnoozeSettings.snoozeIdFor(12345, 1));
    });

    test('回ごとに違うID', () {
      final ids = SnoozeSettings.allSnoozeIds(12345);
      expect(ids.toSet().length, ids.length);
    });

    test('別の薬・時刻のIDとぶつからない', () {
      final a = SnoozeSettings.allSnoozeIds(12345).toSet();
      final b = SnoozeSettings.allSnoozeIds(99999).toSet();
      expect(a.intersection(b), isEmpty);
    });

    test('本体の通知IDとはぶつからない', () {
      const base = 12344; // 偶数
      expect(SnoozeSettings.allSnoozeIds(base).contains(base), isFalse);
    });

    test('IDは正の32bit範囲に収まる', () {
      for (final id in SnoozeSettings.allSnoozeIds(0x7ffffffe)) {
        expect(id, greaterThan(0));
        expect(id, lessThanOrEqualTo(0x7fffffff));
      }
    });
  });

  group('snoozeTimeFor', () {
    test('間隔 × 回数だけ後ろにずれる', () {
      const s = SnoozeSettings(intervalMinutes: 15);
      final base = DateTime(2026, 8, 4, 8);
      expect(s.snoozeTimeFor(base, 1), DateTime(2026, 8, 4, 8, 15));
      expect(s.snoozeTimeFor(base, 3), DateTime(2026, 8, 4, 8, 45));
    });

    test('日付をまたいでも正しい', () {
      const s = SnoozeSettings(intervalMinutes: 30);
      final base = DateTime(2026, 8, 4, 23, 45);
      expect(s.snoozeTimeFor(base, 1), DateTime(2026, 8, 5, 0, 15));
    });
  });

  test('copyWith は指定した項目だけ変える', () {
    const s = SnoozeSettings();
    final t = s.copyWith(intervalMinutes: 30);
    expect(t.intervalMinutes, 30);
    expect(t.enabled, s.enabled);
    expect(t.repeatCount, s.repeatCount);
  });
}
