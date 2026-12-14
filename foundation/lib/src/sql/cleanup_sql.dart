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
import 'package:fiber_analytika/src/stored/context_id.dart';
import 'package:fiber_analytika/src/stored/heatmap_cell.dart';
import 'package:fiber_analytika/src/tables/heatmap_cell_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// The reads that clean up after sessions were deleted: the setups no row
/// uses anymore, and the cells of the heatmaps counted anew from the taps
/// kept.
abstract interface class CleanupSql {
  /// The setups of the device no session nor visit points to.
  @SqlQuery(
    'SELECT id FROM analytika_contexts WHERE id NOT IN '
    '(SELECT context_id FROM analytika_sessions WHERE context_id IS NOT NULL '
    'UNION SELECT context_id FROM analytika_screen_visits '
    'WHERE context_id IS NOT NULL)',
  )
  List<ContextId> unusedContexts();

  /// The cells of every heatmap, counted from the interactions kept with a
  /// position: the taps of [tap], [doubleTap] and [longPress], the taps of
  /// [deadTap] and the bursts of [rageTap], each cell computed as
  /// `heatmapCellOf` does.
  @SqlQuery(
    'SELECT visits.screen AS screen, '
    'MAX(0, MIN(CAST(interactions.y * $heatmapRows AS INTEGER), '
    '${heatmapRows - 1})) * $heatmapColumns + '
    'MAX(0, MIN(CAST(interactions.x * $heatmapColumns AS INTEGER), '
    '${heatmapColumns - 1})) AS cell, '
    'SUM(interactions.kind IN (:tap, :doubleTap, :longPress)) AS taps, '
    'SUM(interactions.kind = :deadTap) AS dead_taps, '
    'SUM(interactions.kind = :rageTap) AS rage_taps '
    'FROM analytika_interactions AS interactions '
    'JOIN analytika_screen_visits AS visits '
    'ON visits.id = interactions.visit_id '
    'WHERE interactions.kind IN '
    '(:tap, :doubleTap, :longPress, :deadTap, :rageTap) '
    'AND interactions.x IS NOT NULL AND interactions.y IS NOT NULL '
    'GROUP BY visits.screen, cell',
  )
  List<HeatmapCellRow> heatmapCells({
    required InteractionKind tap,
    required InteractionKind doubleTap,
    required InteractionKind longPress,
    required InteractionKind deadTap,
    required InteractionKind rageTap,
  });
}
