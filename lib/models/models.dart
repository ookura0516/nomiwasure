// のみわすれゼロ — データモデル

/// 登録した「おくすり」。
class Medicine {
  final String id;
  String name;
  String memo;
  String? photoPath;
  String dosageText; // 用法用量メモ（例: 1回1錠）
  double stock; // 残量
  String unit; // 単位（錠・包・mL など）
  double lowThreshold; // この残量以下で通知
  bool notifyLow; // 残量少 通知の ON/OFF
  int color; // カードの色（ARGB）
  int createdAt; // epoch ms
  bool archived;
  int sortOrder;

  Medicine({
    required this.id,
    required this.name,
    this.memo = '',
    this.photoPath,
    this.dosageText = '',
    this.stock = 0,
    this.unit = '錠',
    this.lowThreshold = 5,
    this.notifyLow = true,
    this.color = 0xFF1F8A70,
    required this.createdAt,
    this.archived = false,
    this.sortOrder = 0,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'memo': memo,
        'photo_path': photoPath,
        'dosage_text': dosageText,
        'stock': stock,
        'unit': unit,
        'low_threshold': lowThreshold,
        'notify_low': notifyLow ? 1 : 0,
        'color': color,
        'created_at': createdAt,
        'archived': archived ? 1 : 0,
        'sort_order': sortOrder,
      };

  factory Medicine.fromMap(Map<String, Object?> m) => Medicine(
        id: m['id'] as String,
        name: m['name'] as String,
        memo: (m['memo'] as String?) ?? '',
        photoPath: m['photo_path'] as String?,
        dosageText: (m['dosage_text'] as String?) ?? '',
        stock: (m['stock'] as num?)?.toDouble() ?? 0,
        unit: (m['unit'] as String?) ?? '錠',
        lowThreshold: (m['low_threshold'] as num?)?.toDouble() ?? 5,
        notifyLow: (m['notify_low'] as int? ?? 1) == 1,
        color: (m['color'] as int?) ?? 0xFF1F8A70,
        createdAt: (m['created_at'] as int?) ?? 0,
        archived: (m['archived'] as int? ?? 0) == 1,
        sortOrder: (m['sort_order'] as int?) ?? 0,
      );

  bool get isLow => stock <= lowThreshold;
}

/// 1日の中での服薬時刻（例: 08:00）。1つの薬に複数持てる。
class ReminderTime {
  final String id;
  final String medicineId;
  String time; // "HH:mm"
  bool enabled;

  ReminderTime({
    required this.id,
    required this.medicineId,
    required this.time,
    this.enabled = true,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'medicine_id': medicineId,
        'time': time,
        'enabled': enabled ? 1 : 0,
      };

  factory ReminderTime.fromMap(Map<String, Object?> m) => ReminderTime(
        id: m['id'] as String,
        medicineId: m['medicine_id'] as String,
        time: m['time'] as String,
        enabled: (m['enabled'] as int? ?? 1) == 1,
      );

  int get hour => int.parse(time.split(':')[0]);
  int get minute => int.parse(time.split(':')[1]);

  /// 通知ID（int）。medicineId と time から安定的に生成。
  int get notificationId {
    final base = '$medicineId@$time';
    return base.hashCode & 0x7fffffff;
  }
}

/// 服用記録（飲んだ／スキップ）。
class IntakeLog {
  final String id;
  final String medicineId;
  final String? scheduledTime; // 予定時刻 "HH:mm"（その場記録なら null）
  final int takenAt; // 実際の記録時刻 epoch ms
  final String date; // "yyyy-MM-dd"
  final String status; // 'taken' / 'skipped'

  IntakeLog({
    required this.id,
    required this.medicineId,
    this.scheduledTime,
    required this.takenAt,
    required this.date,
    this.status = 'taken',
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'medicine_id': medicineId,
        'scheduled_time': scheduledTime,
        'taken_at': takenAt,
        'date': date,
        'status': status,
      };

  factory IntakeLog.fromMap(Map<String, Object?> m) => IntakeLog(
        id: m['id'] as String,
        medicineId: m['medicine_id'] as String,
        scheduledTime: m['scheduled_time'] as String?,
        takenAt: (m['taken_at'] as int?) ?? 0,
        date: m['date'] as String,
        status: (m['status'] as String?) ?? 'taken',
      );

  bool get isTaken => status == 'taken';
}

/// 1つの薬＋その服薬時刻リストをまとめた表示用オブジェクト。
class MedicineWithTimes {
  final Medicine medicine;
  final List<ReminderTime> times;
  MedicineWithTimes(this.medicine, this.times);
}

/// 「今日のこの時刻に飲む1回分」を表す表示用オブジェクト。
class DoseSlot {
  final Medicine medicine;
  final ReminderTime reminder;
  final bool taken;
  final IntakeLog? log;
  DoseSlot({
    required this.medicine,
    required this.reminder,
    required this.taken,
    this.log,
  });
}
