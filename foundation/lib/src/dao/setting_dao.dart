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
import 'package:fiber_analytika/src/model/json_read.dart';
import 'package:fiber_analytika/src/stored/analytika_setting.dart';
import 'package:fiber_analytika/src/tables/day_row.dart';
import 'package:fiber_analytika/src/tables/setting_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// The reads and writes of the settings, which outlive the sessions, and
/// of the count of sessions and launches of each calendar day, deleted
/// with the sessions once the day is older than the retention.
///
/// Each setting is kept as text under the name of its [AnalytikaSetting];
/// what the text means is up to the caller.
///
/// ```dart
/// daos.settings.save(key: AnalytikaSetting.sessionCount, value: '3');
/// daos.settings.values()[AnalytikaSetting.sessionCount]; // '3'
/// ```
final class SettingDao extends AnalytikaDao {
  /// The DAO of the settings of [tables].
  SettingDao(super.tables);

  /// Every value of the table of the settings, read in one query, by its
  /// key.
  ///
  /// The keys this version does not know, written by a later one, are left
  /// out rather than misread.
  Map<AnalytikaSetting, String> values() => {
    for (final row in tables.settings.all.get())
      if (enumNamed(values: AnalytikaSetting.values, name: row.key) case final AnalytikaSetting key) key: row.value,
  };

  /// Keeps [value] under [key], replacing the value kept before.
  void save({required AnalytikaSetting key, required String value}) =>
      tables.settings.upsert(SettingRow(key: key.name, value: value)).orThrow();

  /// Keeps [value] under [key] unless a value is kept there already, and
  /// returns whether it was written.
  ///
  /// The first launch and the first version are kept this way: the value
  /// written first stays.
  bool saveOnce({required AnalytikaSetting key, required String value}) =>
      tables.settings.insert(SettingRow(key: key.name, value: value)) is Written<SettingRow>;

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
