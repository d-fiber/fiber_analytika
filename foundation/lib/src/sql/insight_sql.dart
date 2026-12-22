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

import 'package:fiber_analytika/src/model/screen_count.dart';
import 'package:fiber_analytika/src/model/screen_exit.dart';
import 'package:fiber_analytika/src/model/screen_name.dart';
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/model/slow/slow_screen.dart';
import 'package:fiber_analytika/src/sql/feature_totals.dart';
import 'package:fiber_analytika/src/sql/frustration_totals.dart';
import 'package:fiber_analytika/src/sql/screen_ending_count.dart';
import 'package:fiber_analytika/src/tables/heatmap_cell_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// The reads of the insights that compare each visit with the others of
/// its session or of its screen: the last screens, the transitions, the
/// frustration and the rendering, each one statement.
///
/// The columns kept in milliseconds are read as microseconds, the unit of
/// a [Duration] read back, and an average is rounded to the microsecond.
abstract interface class InsightSql {
  /// How the sessions other than [current] ended: their last screen and
  /// how its visit closed, every session when [current] is `null`.
  @SqlQuery(
    'SELECT visits.screen AS screen, visits.exit AS exit, '
    'COUNT(*) AS count FROM analytika_screen_visits AS visits JOIN '
    '(SELECT session_id, MAX(position) AS last '
    'FROM analytika_screen_visits '
    'WHERE session_id IS NOT :current GROUP BY session_id) AS ends '
    'ON visits.session_id = ends.session_id AND visits.position = ends.last '
    'GROUP BY visits.screen, visits.exit',
  )
  List<ScreenEndingCount> endings(SessionId? current);

  /// The [count] screens the sessions other than [current] ended on the
  /// most often, the most frequent first.
  @SqlQuery(
    'SELECT visits.screen AS screen, COUNT(*) AS count '
    'FROM analytika_screen_visits AS visits '
    'WHERE visits.session_id IS NOT :current '
    'AND visits.position = (SELECT MAX(position) '
    'FROM analytika_screen_visits WHERE session_id = visits.session_id) '
    'GROUP BY visits.screen ORDER BY count DESC, screen LIMIT :count',
  )
  List<ScreenCount> lastScreens({required SessionId? current, required int count});

  /// The screens visited [offset] visits away from [screen] in the same
  /// session, the screen itself left out, the most frequent first.
  @SqlQuery(
    'SELECT other.screen AS screen, COUNT(*) AS count '
    'FROM analytika_screen_visits AS visit '
    'JOIN analytika_screen_visits AS other '
    'ON other.session_id = visit.session_id '
    'AND other.position = visit.position + :offset '
    'WHERE visit.screen = :screen AND other.screen != visit.screen '
    'GROUP BY other.screen ORDER BY count DESC, other.screen',
  )
  List<ScreenCount> transitions({required ScreenName screen, required int offset});

  /// The signs of frustration of the visits of [screen]: a visit closed
  /// by [back] while visible less than [quickBack] is a quick back.
  @SqlQuery(
    'SELECT COUNT(*) AS visits, '
    'COALESCE(SUM(rage_taps), 0) AS rage_taps, '
    'COALESCE(SUM(dead_taps), 0) AS dead_taps, '
    'COALESCE(SUM(errors_shown + field_errors), 0) AS errors, '
    'COALESCE(SUM(exit = :back AND visible_ms * 1000 < :quickBack), 0) '
    'AS quick_backs, '
    'COALESCE(SUM(ping_pong), 0) AS ping_pongs '
    'FROM analytika_screen_visits WHERE screen = :screen',
  )
  FrustrationTotals? frustration({required ScreenName screen, required ScreenExit back, required Duration quickBack});

  /// The rendering of each screen, the slowest to settle first.
  @SqlQuery(
    'SELECT screen, COUNT(*) AS visits, SUM(frames) AS frames, '
    'SUM(slow_frames) AS slow_frames, '
    'CAST(ROUND(AVG(first_frame_ms) * 1000) AS INTEGER) '
    'AS average_first_frame, '
    'CAST(ROUND(AVG(stable_render_ms) * 1000) AS INTEGER) '
    'AS average_stable_render, '
    'MAX(stable_render_ms) * 1000 AS worst_stable_render '
    'FROM analytika_screen_visits GROUP BY screen '
    'ORDER BY average_stable_render IS NULL, average_stable_render DESC, '
    'slow_frames DESC, screen',
  )
  List<SlowScreen> slowScreens();

  /// The cells of the heatmap of [screen].
  @SqlQuery(
    'SELECT screen, cell, taps, dead_taps, rage_taps FROM analytika_heatmap '
    'WHERE screen = :screen',
  )
  List<HeatmapCellRow> heatmapCells(ScreenName screen);

  /// The named features used in the sessions kept, the one used by the
  /// most sessions first, then the most uses, then by kind and name.
  @SqlQuery(
    'SELECT kind, name, SUM(uses) AS uses, COUNT(*) AS sessions, '
    'MIN(first_at) AS first_at, MAX(last_at) AS last_at '
    'FROM analytika_feature_uses GROUP BY kind, name '
    'ORDER BY sessions DESC, uses DESC, kind, name',
  )
  List<FeatureTotals> featureTotals();
}
