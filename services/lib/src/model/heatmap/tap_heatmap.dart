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
import 'package:fiber_parity/fiber_parity.dart';
import 'package:fiber_services_analytika/src/model/heatmap/heatmap_grid.dart';
import 'package:flutter/foundation.dart';

/// Where the taps of one screen landed, counted on a grid of [columns] by
/// [rows] cells, as `Analytika.screens.heatmap` gives it.
///
/// A position is relative to the view, from 0 to 1 on each axis, so a
/// heatmap holds no pixel and no content. The grid covers the taps of the
/// sessions kept by the retention.
///
/// ```dart
/// final heatmap = Analytika.screens.heatmap(const ScreenName('/')).value;
/// final hot = heatmap.taps.countAt(column: 10, row: 39);
/// ```
@immutable
final class TapHeatmap with Parity {
  /// How many cells across the screen: 20, about one per fingertip on a
  /// phone.
  static const int columns = heatmapColumns;

  /// How many cells down the screen: 40, so that a cell of a phone held
  /// upright is about square.
  static const int rows = heatmapRows;

  /// The screen.
  final ScreenName screen;

  /// The taps, double taps and long presses on something that reacts.
  final HeatmapGrid taps;

  /// The taps on nothing that reacts.
  final HeatmapGrid deadTaps;

  /// The bursts of rage taps, each at the place of the tap that completed
  /// it.
  final HeatmapGrid rageTaps;

  /// The heatmap of [screen].
  const TapHeatmap({required this.screen, required this.taps, required this.deadTaps, required this.rageTaps});

  /// The heatmap of a screen never tapped.
  TapHeatmap.empty(this.screen)
    : taps = HeatmapGrid.empty(columns: columns, rows: rows),
      deadTaps = HeatmapGrid.empty(columns: columns, rows: rows),
      rageTaps = HeatmapGrid.empty(columns: columns, rows: rows);

  /// The cell a position at [x] across and [y] down, each from 0 to 1,
  /// falls in.
  @internal
  static int cellOf({required double x, required double y}) => heatmapCellOf(x: x, y: y);

  /// Whether no tap landed on the screen.
  bool get isEmpty => taps.total == 0 && deadTaps.total == 0 && rageTaps.total == 0;

  @override
  void props(ParityProps props) => props
    ..value(name: 'screen', value: screen)
    ..value(name: 'taps', value: taps)
    ..value(name: 'deadTaps', value: deadTaps)
    ..value(name: 'rageTaps', value: rageTaps);
}
