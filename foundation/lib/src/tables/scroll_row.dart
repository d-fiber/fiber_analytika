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

import 'package:fiber_analytika/src/model/scrollable_name.dart';
import 'package:fiber_analytika/src/stored/visit_id.dart';
import 'package:fiber_analytika/src/tables/visit_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// How far a visit scrolled one of its scrollables: a row of
/// `analytika_visit_scrolls`, deleted with its visit.
@Table(name: 'visit_scrolls', primaryKey: ['visitId', 'scrollable'])
final class ScrollRow {
  /// The visit that scrolled it.
  @References(table: VisitRow, onDelete: OnChange.cascade)
  final VisitId visitId;

  /// The scrollable.
  final ScrollableName scrollable;

  /// The deepest it went, in percent.
  final int maxPercent;

  /// The row of [scrollable] in the visit [visitId].
  const ScrollRow({required this.visitId, required this.scrollable, required this.maxPercent});
}
