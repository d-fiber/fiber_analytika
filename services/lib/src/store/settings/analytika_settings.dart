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
import 'package:fiber_services_analytika/src/model/usage/retention_status.dart';
import 'package:fiber_services_analytika/src/store/settings/retention_day_setting.dart';
import 'package:fiber_services_analytika/src/time/calendar_days.dart';
import 'package:meta/meta.dart';

/// The values of the table of the settings, read in one query and parsed
/// in one place.
///
/// The indicators read five of them at once: reading the table once
/// rather than once per value saves four queries each time a dashboard
/// refreshes.
@internal
@immutable
final class AnalytikaSettings {
  final Map<AnalytikaSetting, String> _values;

  /// The settings of a map of values, each one kept as text by its key.
  const AnalytikaSettings(this._values);

  /// Every value of the table of the settings of [daos], read in one
  /// query, the keys this version does not know left out.
  factory AnalytikaSettings.read(AnalytikaDaos daos) => AnalytikaSettings(daos.settings.all.get());

  /// How many sessions started since the first launch, 0 before the first
  /// one.
  int get sessionCount => int.tryParse(_values[AnalytikaSetting.sessionCount] ?? '') ?? 0;

  /// When the app was first launched with the analytics on, in UTC,
  /// `null` before the first session.
  DateTime? get firstLaunchAt => switch (int.tryParse(_values[AnalytikaSetting.firstLaunchAt] ?? '')) {
    final int microseconds => timeOf(microseconds),
    null => null,
  };

  /// The version of the app at its first launch, `null` until the system
  /// gave it.
  String? get firstVersion => _values[AnalytikaSetting.firstVersion];

  /// Whether a session started on [day] after the first launch.
  bool isRetained(RetentionDay day) => _values.containsKey(day.setting);

  /// Whether the user came back on [day] at [now]: still pending until
  /// that day passed, counted on the calendar of the device.
  RetentionStatus statusOn({required RetentionDay day, required DateTime now}) {
    if (isRetained(day)) return RetentionStatus.retained;
    final firstLaunchAt = this.firstLaunchAt;
    if (firstLaunchAt == null || calendarDaysBetween(from: firstLaunchAt, to: now) <= day.days) {
      return RetentionStatus.pending;
    }
    return RetentionStatus.notRetained;
  }

  /// The [RetentionStatus] of each [RetentionDay] at [now].
  Map<RetentionDay, RetentionStatus> retentionAt(DateTime now) => {
    for (final day in RetentionDay.values) day: statusOn(day: day, now: now),
  };
}
