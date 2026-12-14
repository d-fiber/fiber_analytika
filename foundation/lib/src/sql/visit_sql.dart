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

import 'package:fiber_analytika/src/model/interaction_kind.dart';
import 'package:fiber_analytika/src/model/screen_name.dart';
import 'package:fiber_analytika/src/sql/screen_frames.dart';
import 'package:fiber_analytika/src/sql/screen_kind_count.dart';
import 'package:fiber_analytika/src/sql/screen_totals.dart';
import 'package:fiber_analytika/src/sql/section_totals.dart';
import 'package:fiber_database/fiber_database.dart';

/// The sums of the visits of each screen, several aggregates per row,
/// which the typed queries would read in one statement per aggregate.
///
/// The columns kept in milliseconds are read as microseconds, the unit of
/// a [Duration] read back, and an average is rounded to the microsecond.
abstract interface class VisitSql {
  /// What the visits of [screen] add up to.
  @SqlQuery(
    'SELECT COUNT(*) AS visits, '
    'COALESCE(SUM(visible_ms), 0) * 1000 AS visible_time, '
    'COALESCE(SUM(taps), 0) AS taps, '
    'COALESCE(SUM(dead_taps), 0) AS dead_taps, '
    'COALESCE(SUM(rage_taps), 0) AS rage_taps, '
    'COALESCE(SUM(snack_bars), 0) AS snack_bars, '
    'COALESCE(SUM(field_errors), 0) AS field_errors, '
    'COALESCE(SUM(sections_seen), 0) AS sections_seen, '
    'AVG(max_scroll) AS average_scroll, '
    'CAST(ROUND(AVG(first_interaction_ms) * 1000) AS INTEGER) '
    'AS average_first_interaction '
    'FROM analytika_screen_visits WHERE screen = :screen',
  )
  ScreenTotals? totals(ScreenName screen);

  /// The sections the visits of [screen] showed, the most seen first.
  @SqlQuery(
    'SELECT sections.name AS name, COUNT(*) AS shown, '
    'COUNT(sections.seen_ms) AS seen, '
    'SUM(sections.visible_ms) * 1000 AS visible_time, '
    'CAST(ROUND(AVG(sections.seen_ms) * 1000) AS INTEGER) AS average_seen_at, '
    'AVG(sections.seen_order) AS average_order '
    'FROM analytika_visit_sections AS sections '
    'JOIN analytika_screen_visits AS visits ON visits.id = sections.visit_id '
    'WHERE visits.screen = :screen GROUP BY sections.name '
    'ORDER BY seen DESC, sections.name',
  )
  List<SectionTotals> sections(ScreenName screen);

  /// The frames of each screen, the one with the most janky frames first.
  @SqlQuery(
    'SELECT screen, COUNT(*) AS visits, SUM(frames) AS frames, '
    'SUM(janky_frames) AS janky_frames, '
    'CAST(ROUND(AVG(first_frame_ms) * 1000) AS INTEGER) '
    'AS average_first_frame, '
    'MAX(worst_frame_us) AS worst_frame '
    'FROM analytika_screen_visits GROUP BY screen '
    'ORDER BY janky_frames DESC, screen',
  )
  List<ScreenFrames> frames();

  /// How many interactions of [error] and of [retry] the visits of each
  /// screen had.
  @SqlQuery(
    'SELECT visits.screen AS screen, interactions.kind AS kind, '
    'COUNT(*) AS count FROM analytika_interactions AS interactions '
    'JOIN analytika_screen_visits AS visits '
    'ON visits.id = interactions.visit_id '
    'WHERE interactions.kind IN (:error, :retry) '
    'GROUP BY visits.screen, interactions.kind',
  )
  List<ScreenKindCount> failures({required InteractionKind error, required InteractionKind retry});
}
