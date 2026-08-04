// Badge (④) definitions for のみわすれゼロ — wired to real intake events via
// badge_sync.dart (emit / emitDaily / setCoverage). Pure Dart constants only.
//
// Medical neutrality: titles are supportive, non-pushy, and never reference a
// specific medicine name. Categories = 服薬記録数 / 連続日数 / 服薬遵守（継続）。
import 'package:ookura_badges/ookura_badges.dart';
import 'package:ookura_foundation/ookura_foundation.dart';

/// Cumulative intake-record event (+1 per recorded dose).
const String kEventIntake = 'intake';

/// "Recorded a dose today" event — feeds the streak (day boundary).
const String kEventIntakeDay = 'intake_day';

/// Coverage key: distinct intake days within the trailing 7-day window (/7).
const String kCoverageWeek = 'days_week';

/// Coverage key: distinct intake days within the trailing 30-day window (/30).
const String kCoverageMonth = 'days_month';

/// Bundled badges (8). Registered to BadgeModule via mergeDefinitions.
const List<Badge> nomiwasureBadges = [
  // --- 服薬記録数（emit kEventIntake の count） ---
  Badge(
    id: 'first_intake',
    tier: 1,
    name: LocaleText({'ja': 'はじめの一歩', 'en': 'First Record'}),
    cond: BadgeCondition(type: 'count', event: kEventIntake, gte: 1),
  ),
  Badge(
    id: 'intake_30',
    tier: 1,
    name: LocaleText({'ja': '30回記録', 'en': '30 Records'}),
    cond: BadgeCondition(type: 'count', event: kEventIntake, gte: 30),
  ),
  Badge(
    id: 'intake_100',
    tier: 2,
    name: LocaleText({'ja': '100回記録', 'en': '100 Records'}),
    cond: BadgeCondition(type: 'count', event: kEventIntake, gte: 100),
  ),
  Badge(
    id: 'intake_300',
    tier: 3,
    name: LocaleText({'ja': '300回記録', 'en': '300 Records'}),
    cond: BadgeCondition(type: 'count', event: kEventIntake, gte: 300),
  ),
  // --- 連続日数（emitDaily → streak） ---
  Badge(
    id: 'streak_3',
    tier: 1,
    name: LocaleText({'ja': '3日つづけて', 'en': '3-Day Streak'}),
    cond: BadgeCondition(type: 'streak', event: kEventIntakeDay, gte: 3),
  ),
  Badge(
    id: 'streak_7',
    tier: 2,
    name: LocaleText({'ja': '1週間つづけて', 'en': '7-Day Streak'}),
    cond: BadgeCondition(type: 'streak', event: kEventIntakeDay, gte: 7),
  ),
  // --- 服薬遵守（継続・setCoverage の網羅率） ---
  Badge(
    id: 'week_full',
    tier: 2,
    name: LocaleText({'ja': '今週まいにち', 'en': 'Full Week'}),
    cond: BadgeCondition(type: 'coverage', key: kCoverageWeek, gte: 1.0),
  ),
  Badge(
    id: 'month_full',
    tier: 3,
    name: LocaleText({'ja': '今月まいにち', 'en': 'Full Month'}),
    cond: BadgeCondition(type: 'coverage', key: kCoverageMonth, gte: 1.0),
  ),
];

/// Locale-resolved badge name (defaults to Japanese).
String badgeName(Badge b, [String locale = 'ja']) =>
    b.name.pick(locale) ?? b.id;
