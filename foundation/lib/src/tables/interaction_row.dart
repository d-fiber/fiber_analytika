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

import 'package:fiber_analytika/src/columns/interaction_detail_column.dart';
import 'package:fiber_analytika/src/model/interaction_kind.dart';
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/model/target_source.dart';
import 'package:fiber_analytika/src/stored/interaction_detail.dart';
import 'package:fiber_analytika/src/stored/visit_id.dart';
import 'package:fiber_analytika/src/tables/session_row.dart';
import 'package:fiber_analytika/src/tables/visit_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// One interaction, every kind in the same columns: a row of
/// `analytika_interactions`, deleted with its session or its visit.
///
/// The index of the kind, the target and the visit covers the counts of a
/// kind, of the taps on a target, and of the errors of each screen.
@Table(
  name: 'interactions',
  indexes: [
    Index(['kind', 'targetSource', 'target', 'visitId']),
  ],
)
final class InteractionRow {
  /// The key the database gave it, in the order of the interactions.
  @PrimaryKey.rowId()
  final int id;

  /// The session it happened in.
  @References(table: SessionRow, onDelete: OnChange.cascade)
  @Indexed()
  final SessionId sessionId;

  /// The visit it happened during, `null` outside of any.
  @References(table: VisitRow, onDelete: OnChange.cascade)
  @Indexed()
  final VisitId? visitId;

  /// When it happened.
  final DateTime at;

  /// What kind of interaction it is.
  final InteractionKind kind;

  /// The label of the widget, form, tabs, overlay or error it is about.
  final String? target;

  /// Where [target] comes from.
  final TargetSource? targetSource;

  /// Where a tap landed across the app, from 0 to 1.
  final double? x;

  /// Where a tap landed down the app, from 0 to 1.
  final double? y;

  /// The number of the kind: taps, milliseconds, index or length.
  final int? amount;

  /// The rare values of the kind, as JSON.
  @Convert(InteractionDetailColumn())
  final InteractionDetail? detail;

  /// The row of an interaction.
  const InteractionRow({
    required this.id,
    required this.sessionId,
    required this.at,
    required this.kind,
    this.visitId,
    this.target,
    this.targetSource,
    this.x,
    this.y,
    this.amount,
    this.detail,
  });
}
