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

/// How many cells across the screen a heatmap counts: 20, about one per
/// fingertip on a phone.
///
/// `analytika_heatmap` keeps each cell by its index, so changing this
/// would misplace every cell already kept.
const int heatmapColumns = 20;

/// How many cells down the screen a heatmap counts: 40, so that a cell of
/// a phone held upright is about square.
///
/// Like [heatmapColumns], it is part of what `analytika_heatmap` keeps.
const int heatmapRows = 40;

/// The index of the cell a position at [x] across and [y] down, each from
/// 0 to 1, falls in, row by row, as `analytika_heatmap` keeps it.
///
/// A position past an edge falls in the nearest cell on that edge.
///
/// ```dart
/// heatmapCellOf(x: 0, y: 0); // 0
/// heatmapCellOf(x: 1, y: 1); // 799, the last cell
/// ```
int heatmapCellOf({required double x, required double y}) =>
    _index(fraction: y, count: heatmapRows) * heatmapColumns + _index(fraction: x, count: heatmapColumns);

int _index({required double fraction, required int count}) => (fraction * count).floor().clamp(0, count - 1);
