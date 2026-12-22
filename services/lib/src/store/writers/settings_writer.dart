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
import 'package:fiber_services_analytika/src/model/usage/retention_day.dart';
import 'package:fiber_services_analytika/src/store/settings/analytika_settings.dart';
import 'package:fiber_services_analytika/src/store/settings/retention_day_setting.dart';
import 'package:fiber_services_analytika/src/time/calendar_days.dart';
import 'package:meta/meta.dart';

/// The writes of the settings, which outlive the sessions, and of the
/// count of sessions and launches of each calendar day, kept as long as
/// the sessions, each telling the streams of the settings.
@internal
final class SettingsWriter {
  final AnalytikaDaos _daos;
  final AnalytikaFeed _feed;

  /// The writes of the settings of [_daos], telling [_feed].
  SettingsWriter({required this._daos, required this._feed});

  /// Every value of the table of the settings, read in one query.
  AnalytikaSettings read() => AnalytikaSettings.read(_daos);

  /// Keeps [count] sessions started, read back by
  /// [AnalytikaSettings.sessionCount].
  void saveSessionCount(int count) => _save(key: AnalytikaSetting.sessionCount, value: '$count');

  /// Keeps [at] as the first launch, unless one was kept already: read
  /// back by [AnalytikaSettings.firstLaunchAt].
  void keepFirstLaunch(DateTime at) =>
      _saveOnce(key: AnalytikaSetting.firstLaunchAt, value: '${at.microsecondsSinceEpoch}');

  /// Keeps [version] as the first version of the app, unless one was kept
  /// already: read back by [AnalytikaSettings.firstVersion].
  void keepFirstVersion(String version) => _saveOnce(key: AnalytikaSetting.firstVersion, value: version);

  /// Keeps that the user came back on [day], read back by
  /// [AnalytikaSettings.isRetained].
  void keepRetained(RetentionDay day) => _saveOnce(key: day.setting, value: 'true');

  /// Counts [sessions] sessions and [launches] launches on the calendar
  /// day of the device of [at], read back by `UsageQueries.retention`.
  void countDay({required DateTime at, int sessions = 0, int launches = 0}) {
    _daos.settings.countDay(day: calendarDayOf(at), sessions: sessions, launches: launches);
    _feed.changed(AnalytikaTable.settings);
  }

  void _save({required AnalytikaSetting key, required String value}) {
    _daos.settings.save(key: key, value: value);
    _feed.changed(AnalytikaTable.settings);
  }

  void _saveOnce({required AnalytikaSetting key, required String value}) {
    if (_daos.settings.saveOnce(key: key, value: value)) {
      _feed.changed(AnalytikaTable.settings);
    }
  }
}
