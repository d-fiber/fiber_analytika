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
import 'package:fiber_services_analytika/src/model/adoption/feature_adoption.dart';
import 'package:fiber_services_analytika/src/model/usage/retention_report.dart';
import 'package:fiber_services_analytika/src/store/settings/analytika_settings.dart';
import 'package:fiber_services_analytika/src/time/calendar_days.dart';
import 'package:meta/meta.dart';

/// The reads of how the app is used over time: the retention on this
/// device and the adoption of its named features.
///
/// Both read small tables kept up to date with each session, launch, tap
/// and section seen, one row per calendar day used and one per feature.
@internal
final class UsageQueries {
  final AnalytikaDaos _daos;

  /// The reads of the usage of [daos].
  const UsageQueries(AnalytikaDaos daos) : _daos = daos;

  /// The retention at [now].
  RetentionReport retention(DateTime now) {
    final settings = AnalytikaSettings.read(_daos);
    final milestones = settings.retentionAt(now);
    final firstUsedAt = settings.firstLaunchAt;
    if (firstUsedAt == null) return RetentionReport.none;
    final today = _dateOf(calendarDayOf(now));
    var daysUsed7 = 0;
    var daysUsed30 = 0;
    var launchesToday = 0;
    var launches7 = 0;
    var launches30 = 0;
    var currentRun = 0;
    var longest = 0;
    DateTime? previous;
    for (final row in _daos.settings.days()) {
      final date = _dateOf(row.day);
      final ago = today.difference(date).inDays;
      final launches = row.launches;
      final isUsed = row.sessions > 0;
      if (ago == 0) {
        launchesToday += launches;
      }
      if (ago >= 0 && ago < 7) {
        launches7 += launches;
        daysUsed7 += isUsed ? 1 : 0;
      }
      if (ago >= 0 && ago < 30) {
        launches30 += launches;
        daysUsed30 += isUsed ? 1 : 0;
      }
      if (!isUsed) continue;
      final isFollowing = previous != null && date.difference(previous).inDays == 1;
      currentRun = isFollowing ? currentRun + 1 : 1;
      if (currentRun > longest) {
        longest = currentRun;
      }
      previous = date;
    }
    final lastUsed = previous;
    final isOngoing = lastUsed != null && today.difference(lastUsed).inDays <= 1;
    final dayNumber = calendarDaysBetween(from: firstUsedAt, to: now);
    final coveredDays = (dayNumber < 0 ? 0 : dayNumber) + 1;
    return RetentionReport(
      firstUsedAt: firstUsedAt,
      dayNumber: dayNumber,
      milestones: milestones,
      daysUsedLast7Days: daysUsed7,
      daysUsedLast30Days: daysUsed30,
      launchesToday: launchesToday,
      launchesLast7Days: launches7,
      launchesLast30Days: launches30,
      launchesPerDay: launches30 / (coveredDays < 30 ? coveredDays : 30),
      currentStreak: isOngoing ? currentRun : 0,
      longestStreak: longest,
    );
  }

  /// The named features used, the one used by the most sessions first.
  List<FeatureAdoption> adoption() {
    final sessions = _daos.sessions.all.count();
    return _daos.insights
        .featureTotals()
        .map(
          (row) => FeatureAdoption(
            kind: row.kind,
            name: row.name,
            uses: row.uses,
            sessions: row.sessions,
            share: sessions == 0 ? 0 : (row.sessions / sessions).clamp(0, 1).toDouble(),
            firstUsedAt: row.firstAt,
            lastUsedAt: row.lastAt,
          ),
        )
        .toList();
  }

  /// The date of [day], a calendar day such as 20261128, at midnight in
  /// UTC so that the days between two dates never shift with summer time.
  static DateTime _dateOf(int day) => DateTime.utc(day ~/ 10000, day ~/ 100 % 100, day % 100);
}
