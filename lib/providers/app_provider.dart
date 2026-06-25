import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../constants.dart';
import '../core/streak/streak_calculator.dart';
import '../db/database_helper.dart';
import '../models/models.dart';
import '../services/notification_service.dart';

class AppProvider extends ChangeNotifier {
  final _db = DatabaseHelper.instance;
  final _uuid = const Uuid();
  static final _dateFmt = DateFormat('yyyy-MM-dd');

  List<MedicineWithTimes> _medicines = [];
  List<MedicineWithTimes> get medicines => _medicines;

  String _familyName = '';
  String get familyName => _familyName;
  bool _notifyOnComplete = false;
  bool get notifyOnComplete => _notifyOnComplete;

  bool _loading = true;
  bool get loading => _loading;

  /// 服用記録のある日付（連続記録の算出用）。
  List<DateTime> _intakeDates = [];

  /// 連続記録（現在/最長）。服用した日を1日として数える。
  ({int current, int best}) get streak => (
        current: StreakCalculator.current(_intakeDates),
        best: StreakCalculator.best(_intakeDates),
      );

  static String dateKey(DateTime d) => _dateFmt.format(d);

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    await NotificationService.instance.init();
    final prefs = await SharedPreferences.getInstance();
    _familyName = prefs.getString(PrefKeys.familyName) ?? '';
    _notifyOnComplete = prefs.getBool(PrefKeys.notifyOnComplete) ?? false;
    await _reload();
    _loading = false;
    notifyListeners();
  }

  Future<void> _reload() async {
    final meds = await _db.getMedicines();
    final all = await _db.getTimes();
    _medicines = meds.map((m) {
      final times = all.where((t) => t.medicineId == m.id).toList()
        ..sort((a, b) => a.time.compareTo(b.time));
      return MedicineWithTimes(m, times);
    }).toList();
    await _loadIntakeDates();
    await NotificationService.instance.rescheduleAll(_medicines);
  }

  /// DBから服用日を読み込み、連続記録用の日付リストを更新する。
  Future<void> _loadIntakeDates() async {
    final dates = await _db.getIntakeDates();
    _intakeDates = dates.map((s) {
      final parts = s.split('-').map(int.parse).toList();
      return DateTime(parts[0], parts[1], parts[2]);
    }).toList();
  }

  MedicineWithTimes? byId(String id) {
    for (final m in _medicines) {
      if (m.medicine.id == id) return m;
    }
    return null;
  }

  String newId() => _uuid.v4();

  // ---- 薬の登録・更新 ----
  Future<void> saveMedicine(Medicine m, List<String> times) async {
    await _db.upsertMedicine(m);
    final list = times.toSet().toList()..sort();
    final reminders = list
        .map((t) => ReminderTime(
            id: _uuid.v4(), medicineId: m.id, time: t, enabled: true))
        .toList();
    await _db.replaceTimes(m.id, reminders);
    await _reload();
    notifyListeners();
  }

  Future<void> deleteMedicine(String id) async {
    final m = byId(id);
    if (m != null) {
      await NotificationService.instance.cancelForMedicine(m.times);
    }
    await _db.deleteMedicine(id);
    await _reload();
    notifyListeners();
  }

  // ---- 今日の服薬スロット ----
  /// 指定日の「飲む予定」一覧（時刻順）。記録済みかどうかも含む。
  Future<List<DoseSlot>> dosesForDate(DateTime day) async {
    final key = dateKey(day);
    final logs = await _db.getLogsForDate(key);
    final slots = <DoseSlot>[];
    for (final mwt in _medicines) {
      for (final t in mwt.times) {
        IntakeLog? matched;
        for (final l in logs) {
          if (l.medicineId == mwt.medicine.id &&
              l.scheduledTime == t.time &&
              l.isTaken) {
            matched = l;
            break;
          }
        }
        slots.add(DoseSlot(
          medicine: mwt.medicine,
          reminder: t,
          taken: matched != null,
          log: matched,
        ));
      }
    }
    slots.sort((a, b) => a.reminder.time.compareTo(b.reminder.time));
    return slots;
  }

  // ---- 服用記録 ----
  /// 飲んだ記録を付け、残量を1減らす。残量少なら通知。
  Future<void> recordTaken(DoseSlot slot, DateTime day) async {
    final log = IntakeLog(
      id: _uuid.v4(),
      medicineId: slot.medicine.id,
      scheduledTime: slot.reminder.time,
      takenAt: DateTime.now().millisecondsSinceEpoch,
      date: dateKey(day),
      status: 'taken',
    );
    await _db.insertLog(log);
    await _decrementStock(slot.medicine, 1);
    await _loadIntakeDates();
    notifyListeners();
  }

  /// 記録を取り消す（残量を戻す）。
  Future<void> undoTaken(DoseSlot slot) async {
    if (slot.log == null) return;
    await _db.deleteLog(slot.log!.id);
    await _decrementStock(slot.medicine, -1);
    await _loadIntakeDates();
    notifyListeners();
  }

  /// その場で1回分を記録（時刻指定なし）。
  Future<void> recordAdhoc(Medicine m) async {
    final now = DateTime.now();
    final log = IntakeLog(
      id: _uuid.v4(),
      medicineId: m.id,
      scheduledTime: null,
      takenAt: now.millisecondsSinceEpoch,
      date: dateKey(now),
      status: 'taken',
    );
    await _db.insertLog(log);
    await _decrementStock(m, 1);
    await _loadIntakeDates();
    notifyListeners();
  }

  Future<void> _decrementStock(Medicine m, double by) async {
    final before = m.stock;
    m.stock = (m.stock - by).clamp(0, double.maxFinite);
    await _db.updateStock(m.id, m.stock);
    // 残量が閾値を下回った瞬間に通知（減ったときのみ）。
    if (by > 0 &&
        m.notifyLow &&
        before > m.lowThreshold &&
        m.stock <= m.lowThreshold) {
      await NotificationService.instance.showLowStock(m);
    }
  }

  /// 残量を補充する。
  Future<void> refill(String id, double amount) async {
    final mwt = byId(id);
    if (mwt == null) return;
    mwt.medicine.stock += amount;
    await _db.updateStock(id, mwt.medicine.stock);
    notifyListeners();
  }

  // ---- カレンダー集計 ----
  Future<Map<DateTime, List<IntakeLog>>> logsForMonth(DateTime month) async {
    final first = DateTime(month.year, month.month, 1);
    final last = DateTime(month.year, month.month + 1, 0);
    final logs =
        await _db.getLogsInRange(dateKey(first), dateKey(last));
    final map = <DateTime, List<IntakeLog>>{};
    for (final l in logs) {
      final parts = l.date.split('-').map(int.parse).toList();
      final d = DateTime(parts[0], parts[1], parts[2]);
      map.putIfAbsent(d, () => []).add(l);
    }
    return map;
  }

  Future<List<IntakeLog>> logsForDate(DateTime day) =>
      _db.getLogsForDate(dateKey(day));

  /// 指定日に「予定されていた服薬回数」（薬×時刻の総数）。
  int scheduledCountForDate(DateTime day) {
    var count = 0;
    for (final mwt in _medicines) {
      count += mwt.times.length;
    }
    return count;
  }

  // ---- 見守り設定 ----
  Future<void> setFamilyName(String name) async {
    _familyName = name;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(PrefKeys.familyName, name);
    notifyListeners();
  }

  Future<void> setNotifyOnComplete(bool v) async {
    _notifyOnComplete = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PrefKeys.notifyOnComplete, v);
    notifyListeners();
  }

  Future<bool> requestNotificationPermission() =>
      NotificationService.instance.requestPermissions();
}
