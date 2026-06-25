import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';

/// sqflite による完全ローカル保存。サーバー無し。
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    final path = p.join(dir, 'nomiwasure.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE medicines (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            memo TEXT,
            photo_path TEXT,
            dosage_text TEXT,
            stock REAL,
            unit TEXT,
            low_threshold REAL,
            notify_low INTEGER,
            color INTEGER,
            created_at INTEGER,
            archived INTEGER,
            sort_order INTEGER
          )
        ''');
        await db.execute('''
          CREATE TABLE reminder_times (
            id TEXT PRIMARY KEY,
            medicine_id TEXT NOT NULL,
            time TEXT NOT NULL,
            enabled INTEGER,
            FOREIGN KEY (medicine_id) REFERENCES medicines (id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE intake_logs (
            id TEXT PRIMARY KEY,
            medicine_id TEXT NOT NULL,
            scheduled_time TEXT,
            taken_at INTEGER,
            date TEXT NOT NULL,
            status TEXT,
            FOREIGN KEY (medicine_id) REFERENCES medicines (id) ON DELETE CASCADE
          )
        ''');
        await db.execute(
            'CREATE INDEX idx_logs_date ON intake_logs (date)');
        await db.execute(
            'CREATE INDEX idx_times_med ON reminder_times (medicine_id)');
      },
    );
  }

  // ---- medicines ----
  Future<List<Medicine>> getMedicines({bool includeArchived = false}) async {
    final db = await database;
    final rows = await db.query(
      'medicines',
      where: includeArchived ? null : 'archived = 0',
      orderBy: 'sort_order ASC, created_at ASC',
    );
    return rows.map(Medicine.fromMap).toList();
  }

  Future<void> upsertMedicine(Medicine m) async {
    final db = await database;
    await db.insert('medicines', m.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteMedicine(String id) async {
    final db = await database;
    await db.delete('medicines', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateStock(String id, double stock) async {
    final db = await database;
    await db.update('medicines', {'stock': stock},
        where: 'id = ?', whereArgs: [id]);
  }

  // ---- reminder_times ----
  Future<List<ReminderTime>> getTimes([String? medicineId]) async {
    final db = await database;
    final rows = await db.query(
      'reminder_times',
      where: medicineId != null ? 'medicine_id = ?' : null,
      whereArgs: medicineId != null ? [medicineId] : null,
      orderBy: 'time ASC',
    );
    return rows.map(ReminderTime.fromMap).toList();
  }

  Future<void> replaceTimes(String medicineId, List<ReminderTime> times) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('reminder_times',
          where: 'medicine_id = ?', whereArgs: [medicineId]);
      for (final t in times) {
        await txn.insert('reminder_times', t.toMap());
      }
    });
  }

  // ---- intake_logs ----
  Future<void> insertLog(IntakeLog log) async {
    final db = await database;
    await db.insert('intake_logs', log.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteLog(String id) async {
    final db = await database;
    await db.delete('intake_logs', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<IntakeLog>> getLogsForDate(String date) async {
    final db = await database;
    final rows = await db
        .query('intake_logs', where: 'date = ?', whereArgs: [date]);
    return rows.map(IntakeLog.fromMap).toList();
  }

  Future<List<IntakeLog>> getLogsInRange(String startDate, String endDate) async {
    final db = await database;
    final rows = await db.query('intake_logs',
        where: 'date >= ? AND date <= ?', whereArgs: [startDate, endDate]);
    return rows.map(IntakeLog.fromMap).toList();
  }

  Future<List<IntakeLog>> getAllLogs() async {
    final db = await database;
    final rows = await db.query('intake_logs', orderBy: 'taken_at DESC');
    return rows.map(IntakeLog.fromMap).toList();
  }

  /// 服用記録のある「日付」一覧（重複なし）。連続記録の算出用。
  Future<List<String>> getIntakeDates() async {
    final db = await database;
    final rows = await db.query('intake_logs',
        columns: ['date'], distinct: true);
    return rows.map((r) => r['date'] as String).toList();
  }
}
