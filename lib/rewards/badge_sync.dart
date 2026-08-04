// Wires badges (④) to real intake data — call on record add/change to supply
// emit / emitDaily / setCoverage, then diff unlocked ids to detect new unlocks.
//
// BadgeModule is registered in boot.dart without onUnlock, so we detect newly
// unlocked badges by before/after diff (the app surfaces the dialog/share).
import 'package:ookura_badges/ookura_badges.dart';

import 'badge_defs.dart';
import 'rewards_stats.dart';

/// Call once after boot. Registers the bundled badges to BadgeModule.
void registerNomiwasureBadges() {
  BadgeModule.instance.mergeDefinitions(nomiwasureBadges);
}

/// Call when a dose is newly recorded. Supplies cumulative / streak / coverage
/// and returns badges newly unlocked by this record (empty if none).
List<Badge> onIntakeRecorded({required List<DateTime> intakeDates}) {
  final module = BadgeModule.instance;
  final before = module.unlocked().map((b) => b.id).toSet();

  module.emit(kEventIntake);
  module.emitDaily(kEventIntakeDay);
  _syncCoverage(module, intakeDates);

  return module
      .unlocked()
      .where((b) => !before.contains(b.id))
      .toList(growable: false);
}

/// Call when records are edited/removed (undo). Counts stay, coverage re-syncs.
void onIntakeChanged({required List<DateTime> intakeDates}) {
  _syncCoverage(BadgeModule.instance, intakeDates);
}

void _syncCoverage(BadgeModule module, List<DateTime> intakeDates) {
  module.setCoverage(kCoverageWeek,
      done: RewardsStats.daysWithin(intakeDates, 7), total: 7);
  module.setCoverage(kCoverageMonth,
      done: RewardsStats.daysWithin(intakeDates, 30), total: 30);
}
