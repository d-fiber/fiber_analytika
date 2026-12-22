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

import 'package:fiber_analytika/gen/database/tables.g.dart';
import 'package:fiber_analytika/src/dao/analytika_dao.dart';
import 'package:fiber_analytika/src/model/adoption/feature_kind.dart';
import 'package:fiber_analytika/src/model/adoption/feature_name.dart';
import 'package:fiber_analytika/src/model/interaction_kind.dart';
import 'package:fiber_analytika/src/model/screen_count.dart';
import 'package:fiber_analytika/src/model/screen_exit.dart';
import 'package:fiber_analytika/src/model/screen_name.dart';
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/model/slow/slow_screen.dart';
import 'package:fiber_analytika/src/sql/feature_totals.dart';
import 'package:fiber_analytika/src/sql/frustration_totals.dart';
import 'package:fiber_analytika/src/sql/screen_ending_count.dart';
import 'package:fiber_analytika/src/stored/heatmap_cell.dart';
import 'package:fiber_analytika/src/stored/replay_kind.dart';
import 'package:fiber_analytika/src/tables/feature_row.dart';
import 'package:fiber_analytika/src/tables/heatmap_cell_row.dart';
import 'package:fiber_analytika/src/tables/replay_row.dart';
import 'package:sqlite3/common.dart';

/// The reads and writes of what the insights read without counting the
/// rows again: the heatmaps, the adoption of the features and the steps of
/// the replays no other table holds, and the statements that add up the
/// visits of the screens.
///
/// A cell and a feature are written by hand-written statements: the cell
/// because it is written at the pace of the taps, the feature because it
/// counts a session once, which no typed update can say.
///
/// ```dart
/// daos.insights.countInHeatmap(
///   screen: const ScreenName('/cart'),
///   kind: InteractionKind.tap,
///   x: 0.5,
///   y: 0.9,
/// );
/// daos.insights.heatmapCells(const ScreenName('/cart')).single.taps; // 1
/// ```
final class InsightDao extends AnalytikaDao {
  late final CommonPreparedStatement _countCell = prepare(
    'INSERT INTO ${tables.heatmap.name} (screen, cell, taps, '
    'dead_taps, rage_taps) VALUES (?, ?, ?, ?, ?) '
    'ON CONFLICT (screen, cell) DO UPDATE SET '
    'taps = taps + excluded.taps, '
    'dead_taps = dead_taps + excluded.dead_taps, '
    'rage_taps = rage_taps + excluded.rage_taps',
  );
  late final CommonPreparedStatement _countFeature = prepare(
    'INSERT INTO ${tables.features.name} (kind, name, uses, sessions, '
    'first_at, last_at, last_session) VALUES (?, ?, 1, 1, ?, ?, ?) '
    'ON CONFLICT (kind, name) DO UPDATE SET uses = uses + 1, '
    'sessions = sessions + (last_session != excluded.last_session), '
    'last_at = excluded.last_at, last_session = excluded.last_session',
  );

  late final CommonPreparedStatement _countFeatureUse = prepare(
    'INSERT INTO ${tables.featureUses.name} (session_id, kind, name, uses, '
    'first_at, last_at) VALUES (?, ?, ?, 1, ?, ?) '
    'ON CONFLICT (session_id, kind, name) DO UPDATE SET uses = uses + 1, '
    'last_at = excluded.last_at',
  );

  /// The DAO of the insights of [tables].
  InsightDao(super.tables);

  /// Counts a tap of [kind] at [x], [y] on [screen] in its heatmap, when
  /// [kind] is one a heatmap counts: a tap, a dead tap or a rage tap.
  ///
  /// [x] and [y] go from 0 to 1 across and down the view, and fall in the
  /// cell [heatmapCellOf] gives.
  void countInHeatmap({
    required ScreenName screen,
    required InteractionKind kind,
    required double x,
    required double y,
  }) {
    final isTap = InteractionKind.taps.contains(kind);
    final isDead = kind == InteractionKind.deadTap;
    final isRage = kind == InteractionKind.rageTap;
    if (!isTap && !isDead && !isRage) return;
    _countCell.execute([
      screen.value,
      heatmapCellOf(x: x, y: y),
      if (isTap) 1 else 0,
      if (isDead) 1 else 0,
      if (isRage) 1 else 0,
    ]);
  }

  /// Counts a use of the feature [name] of [kind] at [at] in the session
  /// [sessionId], the session counted once however many uses it has, in
  /// [features] and in the uses of the session that [featureTotals] adds
  /// up.
  void countFeature({
    required FeatureKind kind,
    required FeatureName name,
    required DateTime at,
    required SessionId sessionId,
  }) {
    final time = at.microsecondsSinceEpoch;
    _countFeature.execute([kind.name, name.value, time, time, sessionId.value]);
    _countFeatureUse.execute([sessionId.value, kind.name, name.value, time, time]);
  }

  /// Adds a step of [kind] to the replay of the session [sessionId], about
  /// [name] and of [amount] when its kind has them.
  void insertReplay({
    required SessionId sessionId,
    required DateTime at,
    required ReplayKind kind,
    String? name,
    int? amount,
  }) => tables.replay
      .insert(ReplayRowDraft(sessionId: sessionId, at: at, kind: kind, name: name, amount: amount))
      .orThrow();

  /// Counts every cell of every heatmap anew from the taps kept, as after
  /// sessions were deleted.
  void rebuildHeatmaps() {
    tables.heatmap.all.entireTable().delete().orThrow();
    tables.heatmap
        .insertAll(
          tables.cleanupSql.heatmapCells(
            tap: InteractionKind.tap,
            doubleTap: InteractionKind.doubleTap,
            longPress: InteractionKind.longPress,
            deadTap: InteractionKind.deadTap,
            rageTap: InteractionKind.rageTap,
          ),
        )
        .orThrow();
  }

  /// The cells of the heatmap of [screen] that counted a tap, in no order.
  List<HeatmapCellRow> heatmapCells(ScreenName screen) => tables.insightSql.heatmapCells(screen);

  /// The screens that have a heatmap, by name.
  List<ScreenName> heatmapScreens() => [
    for (final group in tables.heatmap.groupBy((c) => c.screen).count().orderByKey().get()) group.key,
  ];

  /// The named features used, the one used by the most sessions first,
  /// then the most uses, then by kind and name.
  List<FeatureRow> features() => tables.features
      .order(column: (f) => f.sessions, isDescending: true)
      .order(column: (f) => f.uses, isDescending: true)
      .order(column: (f) => f.kind)
      .order(column: (f) => f.name)
      .get();

  /// The named features used in the sessions kept, added up from their
  /// uses, which go with their session: the one used by the most sessions
  /// first, then the most uses, then by kind and name.
  List<FeatureTotals> featureTotals() => tables.insightSql.featureTotals();

  /// The steps kept for the replay of the session [sessionId], in their
  /// order.
  List<ReplayRow> replayOf(SessionId sessionId) =>
      tables.replay.where((r) => r.sessionId.eq(sessionId)).order(column: (r) => r.id).get();

  /// How many sessions ended on each screen, and how, every session but
  /// [current], which has not ended.
  List<ScreenEndingCount> endings(SessionId? current) => tables.insightSql.endings(current);

  /// The [count] screens most sessions ended on, every session but
  /// [current], the most first.
  List<ScreenCount> lastScreens({required SessionId? current, required int count}) =>
      tables.insightSql.lastScreens(current: current, count: count);

  /// How often each screen was visited [offset] visits away from [screen]
  /// in the same session, the screen itself left out, the most first.
  List<ScreenCount> transitions({required ScreenName screen, required int offset}) =>
      tables.insightSql.transitions(screen: screen, offset: offset);

  /// The signs of frustration of the visits of [screen], a visit left by
  /// [back] within [quickBack] counted as a quick back; `null` when the
  /// statement gives no row.
  FrustrationTotals? frustration({required ScreenName screen, required ScreenExit back, required Duration quickBack}) =>
      tables.insightSql.frustration(screen: screen, back: back, quickBack: quickBack);

  /// The rendering of each screen visited, the slowest to settle first.
  List<SlowScreen> slowScreens() => tables.insightSql.slowScreens();
}
