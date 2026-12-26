// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:fiber_services_analytika/src/model/usage/retention_day.dart';
import 'package:fiber_services_analytika/src/model/usage/retention_status.dart';
import 'package:flutter/foundation.dart';

/// How the user keeps coming back to the app on this device, read with
/// `Analytika.reports.retention`.
///
/// The days are calendar days of the device. The first use, the day since
/// it and the milestones cover the whole life of the app; the launches, the
/// days used and the streaks cover the days the retention keeps, 30 at
/// most.
///
/// ```dart
/// final retention = Analytika.reports.retention.value;
/// if (retention.hasReached(RetentionDay.day7)) {
///   showWeeklyTips();
/// }
/// ```
@immutable
final class RetentionReport with Parity {
  /// The retention before the first session: nothing used yet.
  static const RetentionReport none = RetentionReport(
    milestones: {
      RetentionDay.day1: RetentionStatus.pending,
      RetentionDay.day7: RetentionStatus.pending,
      RetentionDay.day30: RetentionStatus.pending,
    },
    daysUsedLast7Days: 0,
    daysUsedLast30Days: 0,
    launchesToday: 0,
    launchesLast7Days: 0,
    launchesLast30Days: 0,
    launchesPerDay: 0,
    currentStreak: 0,
    longestStreak: 0,
  );

  /// When the app was first used with the analytics on, in UTC: the day
  /// of the install as far as the analytics know it.
  final DateTime? firstUsedAt;

  /// The calendar day since [firstUsedAt]: 0 on the day of the first use,
  /// 1 the day after. `null` before the first use.
  final int? dayNumber;

  /// Whether the user came back on each [RetentionDay] after the first
  /// use.
  final Map<RetentionDay, RetentionStatus> milestones;

  /// How many of the last 7 calendar days, today included, had a session.
  final int daysUsedLast7Days;

  /// How many of the last 30 calendar days, today included, had a session.
  final int daysUsedLast30Days;

  /// How many times the app was launched today, a launch being the start
  /// of the process with the analytics on.
  final int launchesToday;

  /// How many times the app was launched in the last 7 calendar days,
  /// today included.
  final int launchesLast7Days;

  /// How many times the app was launched in the last 30 calendar days,
  /// today included.
  final int launchesLast30Days;

  /// The launches of the last 30 days divided by the days they cover since
  /// the first use, at most 30, 0 before the first use.
  final double launchesPerDay;

  /// How many calendar days in a row had a session, up to today, or up to
  /// yesterday while today has none yet.
  final int currentStreak;

  /// The most calendar days in a row that had a session, among the days
  /// the retention keeps.
  final int longestStreak;

  /// The retention as computed.
  const RetentionReport({
    required this.milestones,
    required this.daysUsedLast7Days,
    required this.daysUsedLast30Days,
    required this.launchesToday,
    required this.launchesLast7Days,
    required this.launchesLast30Days,
    required this.launchesPerDay,
    required this.currentStreak,
    required this.longestStreak,
    this.firstUsedAt,
    this.dayNumber,
  });

  /// The average launches in 7 days, from [launchesPerDay].
  double get launchesPerWeek => launchesPerDay * 7;

  /// Whether [day] has come since the first use: the day of the first use
  /// is day 0.
  bool hasReached(RetentionDay day) => (dayNumber ?? -1) >= day.days;

  /// The report as JSON, for the export.
  Map<String, Object?> toJson() => withoutNulls({
    'firstUsedAt': firstUsedAt?.toIso8601String(),
    'dayNumber': dayNumber,
    'milestones': {for (final entry in milestones.entries) entry.key.name: entry.value.name},
    'daysUsedLast7Days': daysUsedLast7Days,
    'daysUsedLast30Days': daysUsedLast30Days,
    'launchesToday': launchesToday,
    'launchesLast7Days': launchesLast7Days,
    'launchesLast30Days': launchesLast30Days,
    'launchesPerDay': launchesPerDay,
    'currentStreak': currentStreak,
    'longestStreak': longestStreak,
  });

  @override
  void props(ParityProps props) => props
    ..value(name: 'firstUsedAt', value: firstUsedAt)
    ..value(name: 'dayNumber', value: dayNumber)
    ..value(name: 'milestones', value: milestones)
    ..value(name: 'daysUsedLast7Days', value: daysUsedLast7Days)
    ..value(name: 'daysUsedLast30Days', value: daysUsedLast30Days)
    ..value(name: 'launchesToday', value: launchesToday)
    ..value(name: 'launchesLast7Days', value: launchesLast7Days)
    ..value(name: 'launchesLast30Days', value: launchesLast30Days)
    ..value(name: 'launchesPerDay', value: launchesPerDay)
    ..value(name: 'currentStreak', value: currentStreak)
    ..value(name: 'longestStreak', value: longestStreak);
}
