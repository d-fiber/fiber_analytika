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

import 'package:fiber_analytika/src/dao/analytika_dao.dart';
import 'package:fiber_analytika/src/dao/setting_at_key.dart';
import 'package:fiber_analytika/src/dao/setting_selection.dart';
import 'package:fiber_analytika/src/stored/analytika_setting.dart';
import 'package:fiber_analytika/src/tables/day_row.dart';

/// The reads and writes of the settings, which outlive the sessions, and
/// of the count of sessions and launches of each calendar day, deleted
/// with the sessions once the day is older than the retention.
///
/// Each setting is kept as text under the name of its [AnalytikaSetting];
/// what the text means is up to the caller.
///
/// ```dart
/// daos.settings.key(AnalytikaSetting.sessionCount).save('3');
/// daos.settings.all.get()[AnalytikaSetting.sessionCount]; // '3'
/// ```
final class SettingDao extends AnalytikaDao {
  /// The DAO of the settings of [tables].
  SettingDao(super.tables);

  /// Every setting kept, read in one query, by its key.
  ///
  /// ```dart
  /// daos.settings.all.get()[AnalytikaSetting.sessionCount]; // '3'
  /// ```
  SettingSelection get all => SettingSelection(tables);

  /// The setting [key], whose `get()` is `null` while nothing is kept
  /// under it.
  ///
  /// ```dart
  /// daos.settings.key(AnalytikaSetting.sessionCount).save('3');
  /// daos.settings.key(AnalytikaSetting.firstLaunch).insert('2026-11-30');
  /// ```
  SettingAtKey key(AnalytikaSetting key) => SettingAtKey(tables: tables, key: key);

  /// Counts [sessions] sessions and [launches] launches on [day], a
  /// calendar day such as 20261130, in one transaction.
  ///
  /// The row of the day is added by the first count of that day, so a day
  /// the app was not used has no row.
  void countDay({required int day, int sessions = 0, int launches = 0}) => tables.transaction(() {
    final counted = tables.days
        .where((d) => d.day.eq(day))
        .update(
          (o) => o
            ..incrementSessions(sessions)
            ..incrementLaunches(launches),
        )
        .orThrow();
    if (counted == 0) {
      tables.days.insert(DayRow(day: day, sessions: sessions, launches: launches)).orThrow();
    }
  });

  /// The calendar days the app was used or launched, the oldest first.
  List<DayRow> days() => tables.days.order(column: (d) => d.day).get();
}
