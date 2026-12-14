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

import 'package:fiber_analytika/src/columns/milliseconds_column.dart';
import 'package:fiber_analytika/src/model/section_name.dart';
import 'package:fiber_analytika/src/stored/visit_id.dart';
import 'package:fiber_analytika/src/tables/visit_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// One section a visit showed: a row of `analytika_visit_sections`,
/// deleted with its visit.
@Table(name: 'visit_sections', primaryKey: ['visitId', 'name'])
final class SectionRow {
  /// The visit that showed it.
  @References(table: VisitRow, onDelete: OnChange.cascade)
  final VisitId visitId;

  /// The section.
  final SectionName name;

  /// When it first became visible, on the visible clock of the visit.
  @Convert(MillisecondsColumn())
  @ColumnName('first_visible_ms')
  final Duration firstVisibleAt;

  /// When it counted as seen, `null` until then.
  @Convert(MillisecondsColumn())
  @ColumnName('seen_ms')
  final Duration? seenAt;

  /// How long it was visible.
  @Convert(MillisecondsColumn())
  @Default.stored(0)
  @ColumnName('visible_ms')
  final Duration visibleTime;

  /// Its rank among the sections seen, from 1.
  @ColumnName('seen_order')
  final int? order;

  /// The row of the section [name] of the visit [visitId].
  const SectionRow({
    required this.visitId,
    required this.name,
    required this.firstVisibleAt,
    this.seenAt,
    this.visibleTime = Duration.zero,
    this.order,
  });
}
