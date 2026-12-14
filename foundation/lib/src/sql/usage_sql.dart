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

import 'package:fiber_analytika/src/model/run/run_statistics.dart';
import 'package:fiber_analytika/src/model/screen_time.dart';
import 'package:fiber_database/fiber_database.dart';

/// The reads of the indicators and the statistics that add up the
/// sessions, the visits and the runs, a column kept in milliseconds read as
/// microseconds, the unit of a [Duration] read back.
abstract interface class UsageSql {
  /// The average active time of the sessions kept, rounded to the
  /// microsecond, `null` when there is none.
  @SqlQuery(
    'SELECT CAST(ROUND(AVG(active_ms) * 1000) AS INTEGER) AS average '
    'FROM analytika_sessions',
  )
  List<Duration?> averageSessionTime();

  /// The [count] screens the user spent the most time on, the most first.
  @SqlQuery(
    'SELECT screen, SUM(active_ms) * 1000 AS active_time, COUNT(*) AS visits '
    'FROM analytika_screen_visits GROUP BY screen '
    'ORDER BY active_time DESC, screen LIMIT :count',
  )
  List<ScreenTime> topScreens(int count);

  /// The statistics of every run kept: a run in progress counts up to the
  /// last time it was written, and the battery time leaves out the time
  /// spent charging and the runs that started without a level.
  @SqlQuery(
    'SELECT COUNT(*) AS runs, '
    'COALESCE(SUM(COALESCE(ended_at, last_seen_at) - started_at), 0) '
    'AS total_duration, '
    'COALESCE(SUM(active_ms), 0) * 1000 AS total_active_time, '
    'COALESCE(SUM(offline_ms), 0) * 1000 AS total_offline_time, '
    'COALESCE(SUM(battery_consumed), 0) AS battery_consumed, '
    r"COALESCE(SUM(CASE WHEN json_extract(start, '$.batteryLevel') IS NULL "
    'THEN 0 ELSE MAX(0, (COALESCE(ended_at, last_seen_at) - started_at) '
    '/ 1000 - charging_ms) END), 0) * 1000 AS battery_time '
    'FROM analytika_runs',
  )
  RunStatistics? runStatistics();
}
