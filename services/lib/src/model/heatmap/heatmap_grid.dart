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

import 'package:fiber_parity/fiber_parity.dart';
import 'package:flutter/foundation.dart';

/// Counts laid on a grid over the screen: [columns] across, [rows] down,
/// the cell at the top left first, row after row.
@immutable
final class HeatmapGrid with Parity {
  /// How many cells across the screen.
  final int columns;

  /// How many cells down the screen.
  final int rows;

  /// The count of each cell, row after row from the top, each row from the
  /// left.
  final List<int> counts;

  /// A grid of [counts], [columns] by [rows].
  HeatmapGrid({required this.columns, required this.rows, required List<int> counts})
    : assert(counts.length == columns * rows, 'One count per cell.'),
      counts = List.unmodifiable(counts);

  /// An empty grid of [columns] by [rows].
  HeatmapGrid.empty({required this.columns, required this.rows})
    : counts = List.unmodifiable(List<int>.filled(columns * rows, 0));

  /// The count of the cell at [column] across and [row] down, each from 0.
  int countAt({required int column, required int row}) => counts[row * columns + column];

  /// The counts of every cell added up.
  int get total => counts.fold(0, (sum, count) => sum + count);

  /// The largest count of a cell, 0 for an empty grid, to scale the
  /// colors of a drawing.
  int get peak => counts.fold(0, (peak, count) => count > peak ? count : peak);

  @override
  void props(ParityProps props) => props
    ..value(name: 'columns', value: columns)
    ..value(name: 'rows', value: rows)
    ..value(name: 'counts', value: counts);
}
