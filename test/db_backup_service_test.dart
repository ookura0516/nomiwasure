import 'package:flutter_test/flutter_test.dart';
// ffi が sqflite の型(Database/OpenDatabaseOptions/inMemoryDatabasePath)を再エクスポートするため sqflite の直接 import は不要。
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:nomiwasure/services/db_backup_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  Future<Database> openTestDb() async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, v) async {
          await db.execute('''
            CREATE TABLE medicines (
              id TEXT PRIMARY KEY, name TEXT NOT NULL, memo TEXT,
              photo_path TEXT, dosage_text TEXT, stock REAL, unit TEXT,
              low_threshold REAL, notify_low INTEGER, color INTEGER,
              created_at INTEGER, archived INTEGER, sort_order INTEGER)''');
          await db.execute('''
            CREATE TABLE reminder_times (
              id TEXT PRIMARY KEY, medicine_id TEXT NOT NULL, time TEXT NOT NULL,
              enabled INTEGER,
              FOREIGN KEY (medicine_id) REFERENCES medicines (id) ON DELETE CASCADE)''');
          await db.execute('''
            CREATE TABLE intake_logs (
              id TEXT PRIMARY KEY, medicine_id TEXT NOT NULL, scheduled_time TEXT,
              taken_at INTEGER, date TEXT NOT NULL, status TEXT,
              FOREIGN KEY (medicine_id) REFERENCES medicines (id) ON DELETE CASCADE)''');
        },
      ),
    );
    return db;
  }

  DbBackupService serviceFor(Database db) => DbBackupService(
        appId: 'nomiwasure',
        tables: ['medicines', 'reminder_times', 'intake_logs'],
        openDb: () async => db,
      );

  test('エクスポート→インポートで薬・時刻・履歴が往復する', () async {
    final db = await openTestDb();
    await db.insert('medicines', {
      'id': 'm1', 'name': 'ロキソニン', 'memo': '頓服', 'stock': 10.0,
      'unit': '錠', 'low_threshold': 3.0, 'notify_low': 1, 'color': 0xFF0000,
      'created_at': 1, 'archived': 0, 'sort_order': 0
    });
    await db.insert('reminder_times', {
      'id': 't1', 'medicine_id': 'm1', 'time': '08:00', 'enabled': 1
    });
    await db.insert('intake_logs', {
      'id': 'l1', 'medicine_id': 'm1', 'scheduled_time': '08:00',
      'taken_at': 123, 'date': '2026-06-21', 'status': 'taken'
    });

    final svc = serviceFor(db);
    final json = await svc.exportToJsonString();
    expect(json, contains('"app": "nomiwasure"'));
    expect(json, contains('ロキソニン'));

    // 全削除してから復元
    await db.delete('intake_logs');
    await db.delete('reminder_times');
    await db.delete('medicines');
    expect((await db.query('medicines')), isEmpty);

    final result = await svc.importFromString(json);
    expect(result.restoredRows, 3);
    expect((await db.query('medicines')).length, 1);
    expect((await db.query('reminder_times')).first['time'], '08:00');
    expect((await db.query('intake_logs')).first['status'], 'taken');
    await db.close();
  });

  test('別アプリのバックアップは拒否される', () async {
    final db = await openTestDb();
    final svc = serviceFor(db);
    expect(
      () => svc.importFromString('{"app":"kakurega","schema":1,"data":{}}'),
      throwsA(isA<BackupException>()),
    );
    await db.close();
  });

  test('壊れた JSON は例外になる', () async {
    final db = await openTestDb();
    final svc = serviceFor(db);
    expect(
      () => svc.importFromString('not json'),
      throwsA(isA<BackupException>()),
    );
    await db.close();
  });
}
