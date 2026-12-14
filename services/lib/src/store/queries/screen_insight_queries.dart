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
import 'package:fiber_services_analytika/src/model/exit/exit_screen.dart';
import 'package:fiber_services_analytika/src/model/exit/session_ending.dart';
import 'package:fiber_services_analytika/src/model/frustration/frustration_score.dart';
import 'package:fiber_services_analytika/src/model/frustration/screen_frustration.dart';
import 'package:fiber_services_analytika/src/model/heatmap/heatmap_grid.dart';
import 'package:fiber_services_analytika/src/model/heatmap/tap_heatmap.dart';
import 'package:fiber_services_analytika/src/store/queries/frustration_totals_score.dart';
import 'package:meta/meta.dart';

/// The reads of what the screens tell beyond their counters: where the
/// sessions end, how much each screen frustrates, how slow it renders, and
/// where its taps land.
@internal
final class ScreenInsightQueries {
  final InsightDao _dao;

  /// The reads of the insights of [daos].
  ScreenInsightQueries(AnalytikaDaos daos) : _dao = daos.insights;

  /// The screens the ended sessions ended on, every session but [current],
  /// the most frequent first.
  List<ExitScreen> exits(SessionId? current) {
    final endings = <ScreenName, Map<SessionEnding, int>>{};
    var total = 0;
    for (final row in _dao.endings(current)) {
      final count = row.count;
      final ending = _endingOf(row.exit);
      final byEnding = endings[row.screen] ??= {};
      byEnding[ending] = (byEnding[ending] ?? 0) + count;
      total += count;
    }
    final screens = [
      for (final MapEntry(key: screen, value: byEnding) in endings.entries)
        ExitScreen(
          screen: screen,
          sessions: byEnding.values.fold(0, (sum, count) => sum + count),
          share: byEnding.values.fold(0, (sum, count) => sum + count) / total,
          endings: Map.unmodifiable(byEnding),
        ),
    ];
    return screens..sort(
      (a, b) => a.sessions != b.sessions ? b.sessions.compareTo(a.sessions) : a.screen.value.compareTo(b.screen.value),
    );
  }

  /// The frustration of the visits of [screen].
  ScreenFrustration frustration(ScreenName screen) {
    final totals = _dao.frustration(screen: screen, back: ScreenExit.back, quickBack: FrustrationScore.quickBackLimit);
    if (totals == null || totals.visits == 0) {
      return ScreenFrustration.none(screen);
    }
    return ScreenFrustration(screen: screen, visits: totals.visits, total: totals.score);
  }

  /// The rendering of each screen visited, the slowest to settle first.
  List<SlowScreen> slowScreens() => _dao.slowScreens();

  /// The heatmap of [screen].
  TapHeatmap heatmap(ScreenName screen) {
    const cells = TapHeatmap.columns * TapHeatmap.rows;
    final taps = List<int>.filled(cells, 0);
    final dead = List<int>.filled(cells, 0);
    final rage = List<int>.filled(cells, 0);
    for (final row in _dao.heatmapCells(screen)) {
      final cell = row.cell;
      if (cell < 0 || cell >= cells) continue;
      taps[cell] = row.taps;
      dead[cell] = row.deadTaps;
      rage[cell] = row.rageTaps;
    }
    return TapHeatmap(screen: screen, taps: _grid(taps), deadTaps: _grid(dead), rageTaps: _grid(rage));
  }

  /// The screens that have a heatmap, by name.
  List<ScreenName> heatmapScreens() => _dao.heatmapScreens();

  static SessionEnding _endingOf(ScreenExit? exit) => switch (exit) {
    ScreenExit.background => SessionEnding.background,
    ScreenExit.sessionEnd => SessionEnding.closed,
    null => SessionEnding.stopped,
    ScreenExit.covered || ScreenExit.back || ScreenExit.replaced || ScreenExit.removed => SessionEnding.navigatedAway,
  };

  static HeatmapGrid _grid(List<int> counts) =>
      HeatmapGrid(columns: TapHeatmap.columns, rows: TapHeatmap.rows, counts: counts);
}
