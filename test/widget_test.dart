import 'package:flutter_test/flutter_test.dart';
import 'package:nomiwasure/models/models.dart';

void main() {
  group('Medicine モデル', () {
    test('toMap / fromMap で往復できる', () {
      final m = Medicine(
        id: 'abc',
        name: 'ロキソニン',
        dosageText: '1回1錠',
        stock: 12,
        unit: '錠',
        lowThreshold: 5,
        notifyLow: true,
        color: 0xFF1F8A70,
        createdAt: 1700000000000,
      );
      final back = Medicine.fromMap(m.toMap());
      expect(back.id, m.id);
      expect(back.name, m.name);
      expect(back.dosageText, m.dosageText);
      expect(back.stock, m.stock);
      expect(back.notifyLow, true);
      expect(back.color, 0xFF1F8A70);
    });

    test('isLow は残量が閾値以下のとき true', () {
      final m =
          Medicine(id: '1', name: 'x', createdAt: 0, stock: 5, lowThreshold: 5);
      expect(m.isLow, true);
      m.stock = 6;
      expect(m.isLow, false);
    });
  });

  group('ReminderTime', () {
    test('hour / minute を時刻文字列から取り出す', () {
      final t = ReminderTime(id: 't', medicineId: 'm', time: '08:30');
      expect(t.hour, 8);
      expect(t.minute, 30);
    });

    test('notificationId は同じ入力で安定し、非負', () {
      final a = ReminderTime(id: 't1', medicineId: 'm', time: '08:00');
      final b = ReminderTime(id: 't2', medicineId: 'm', time: '08:00');
      expect(a.notificationId, b.notificationId);
      expect(a.notificationId >= 0, true);
    });

    test('時刻が違えば notificationId も変わる', () {
      final a = ReminderTime(id: 't', medicineId: 'm', time: '08:00');
      final b = ReminderTime(id: 't', medicineId: 'm', time: '20:00');
      expect(a.notificationId == b.notificationId, false);
    });
  });

  group('IntakeLog', () {
    test('toMap / fromMap で往復でき、isTaken が機能する', () {
      final log = IntakeLog(
        id: 'l1',
        medicineId: 'm1',
        scheduledTime: '08:00',
        takenAt: 1700000000000,
        date: '2026-06-12',
        status: 'taken',
      );
      final back = IntakeLog.fromMap(log.toMap());
      expect(back.date, '2026-06-12');
      expect(back.scheduledTime, '08:00');
      expect(back.isTaken, true);
    });
  });
}
