import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/models.dart';
import 'snooze_settings.dart';

/// 服薬リマインダー（毎日繰り返し）と残量少通知を扱うローカル通知サービス。
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// 再通知の設定。アプリ起動時に読み込んだ値を入れておく。
  SnoozeSettings snooze = const SnoozeSettings();

  static const _reminderChannel = AndroidNotificationChannel(
    'reminder_channel',
    '服薬リマインダー',
    description: 'お薬の服用時刻をお知らせします',
    importance: Importance.max,
  );
  static const _lowStockChannel = AndroidNotificationChannel(
    'low_stock_channel',
    '残量のお知らせ',
    description: 'お薬の残りが少なくなったらお知らせします',
    importance: Importance.high,
  );

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Tokyo'));
    }

    const androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(_reminderChannel);
    await android?.createNotificationChannel(_lowStockChannel);

    _ready = true;
  }

  /// 通知の許可を求める（iOS / Android 13+）。
  Future<bool> requestPermissions() async {
    await init();
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      final granted = await ios.requestPermissions(
          alert: true, badge: true, sound: true);
      return granted ?? false;
    }
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      final granted = await android.requestNotificationsPermission();
      return granted ?? false;
    }
    return true;
  }

  /// 全リマインダーを組み直す。
  Future<void> rescheduleAll(List<MedicineWithTimes> all) async {
    await init();
    await _plugin.cancelAll();
    for (final mwt in all) {
      if (mwt.medicine.archived) continue;
      for (final t in mwt.times) {
        if (!t.enabled) continue;
        await _scheduleDaily(mwt.medicine, t);
      }
    }
  }

  /// その時刻ぶんの再通知を取り消す。飲んだ記録を付けた瞬間に呼ぶ。
  Future<void> cancelSnoozes(ReminderTime t) async {
    await init();
    for (final id in SnoozeSettings.allSnoozeIds(t.notificationId)) {
      await _plugin.cancel(id);
    }
  }

  Future<void> _scheduleDaily(Medicine m, ReminderTime t) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
        tz.local, now.year, now.month, now.day, t.hour, t.minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _reminderChannel.id,
        _reminderChannel.name,
        channelDescription: _reminderChannel.description,
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
      ),
      iOS: const DarwinNotificationDetails(),
    );
    try {
      await _plugin.zonedSchedule(
        t.notificationId,
        'お薬の時間です',
        '${m.name}${m.dosageText.isNotEmpty ? '（${m.dosageText}）' : ''} を飲みましょう',
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time, // 毎日同時刻
      );
      // 「通知は来たが手が離せず忘れた」を拾うため、記録が付くまで
      // 一定間隔で追い通知を出す。飲んだ記録を付けた時点で取り消される。
      for (var k = 1; k <= snooze.effectiveRepeats; k++) {
        await _plugin.zonedSchedule(
          SnoozeSettings.snoozeIdFor(t.notificationId, k),
          'まだ飲んでいませんか？',
          '${m.name}${m.dosageText.isNotEmpty ? '（${m.dosageText}）' : ''} の時間から'
              '${snooze.intervalMinutes * k}分経ちました',
          tz.TZDateTime.from(
              snooze.snoozeTimeFor(scheduled, k), tz.local),
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
    } catch (e) {
      debugPrint('schedule error: $e');
    }
  }

  Future<void> cancelForMedicine(List<ReminderTime> times) async {
    await init();
    for (final t in times) {
      await _plugin.cancel(t.notificationId);
    }
  }

  /// 残量が少なくなったことを即時通知。
  Future<void> showLowStock(Medicine m) async {
    await init();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _lowStockChannel.id,
        _lowStockChannel.name,
        channelDescription: _lowStockChannel.description,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
    );
    final id = ('low@${m.id}'.hashCode) & 0x7fffffff;
    await _plugin.show(
      id,
      'お薬の残りが少なくなっています',
      '${m.name} の残り：約 ${_fmt(m.stock)}${m.unit}。早めの準備をおすすめします。',
      details,
    );
  }

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}
