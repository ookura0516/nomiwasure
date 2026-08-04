// Home widget (⑨) — after intake changes, publish "今日の服薬 / 連続日数" to
// WidgetKit via App Group. Medical neutrality: no medicine names are exposed,
// only today's taken/scheduled counts and the current streak.
//
// The iOS WidgetKit template is generated separately (`okr widget scaffold`).
import 'package:ookura_widget/ookura_widget.dart';

const _publisher = WidgetPublisher(appGroupId: 'group.ookura.nomiwasure');

/// Call after a dose is recorded / undone. Failures are swallowed by publisher.
Future<void> publishNomiwasureWidget({
  required int streakDays,
  required int takenToday,
  required int scheduledToday,
}) async {
  final now = DateTime.now();
  final subtitle = scheduledToday > 0
      ? '今日 $takenToday/$scheduledToday 回'
      : '今日 $takenToday 回記録';
  final progress = scheduledToday > 0
      ? (takenToday / scheduledToday).clamp(0.0, 1.0)
      : (streakDays / 7).clamp(0.0, 1.0);

  final snapshot = WidgetSnapshot(
    headline: '連続服薬',
    value: '$streakDays',
    unit: '日',
    subtitle: subtitle,
    progress: progress.toDouble(),
    deeplink: 'ookura-nomiwasure://today',
    updatedAt: now.toIso8601String(),
  );
  await _publisher.publish(snapshot);
}
