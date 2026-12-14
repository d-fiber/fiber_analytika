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
import 'package:fiber_analytika/src/model/analytika_target.dart';
import 'package:fiber_analytika/src/model/interaction_kind.dart';
import 'package:fiber_analytika/src/model/screen_name.dart';
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/model/target_source.dart';
import 'package:fiber_analytika/src/stored/interaction_detail.dart';
import 'package:fiber_database/fiber_database.dart';

/// An interaction with the screen of the visit it happened during: a row
/// of the view `analytika_interaction_lines`, which the reads of the
/// interactions and the breadcrumbs filter and order.
@DatabaseView(
  name: 'interaction_lines',
  query:
      'SELECT interactions.id AS id, '
      'interactions.session_id AS session_id, interactions.at AS at, '
      'interactions.kind AS kind, interactions.target AS target, '
      'interactions.target_source AS target_source, '
      'interactions.x AS x, interactions.y AS y, '
      'interactions.amount AS amount, interactions.detail AS detail, '
      'visits.screen AS screen FROM analytika_interactions AS interactions '
      'LEFT JOIN analytika_screen_visits AS visits '
      'ON visits.id = interactions.visit_id',
)
final class InteractionLine {
  /// The key of the interaction, in the order of the interactions.
  final int id;

  /// The session it happened in.
  final SessionId sessionId;

  /// When it happened.
  final DateTime at;

  /// What kind of interaction it is.
  final InteractionKind kind;

  /// The label of what it is about.
  final String? target;

  /// Where [target] comes from.
  final TargetSource? targetSource;

  /// Where a tap landed across the app, from 0 to 1.
  final double? x;

  /// Where a tap landed down the app, from 0 to 1.
  final double? y;

  /// The number of the kind.
  final int? amount;

  /// The rare values of the kind.
  @Convert(InteractionDetailColumn())
  final InteractionDetail? detail;

  /// The screen it happened on, `null` outside of any visit.
  final ScreenName? screen;

  /// The line of an interaction.
  const InteractionLine({
    required this.id,
    required this.sessionId,
    required this.at,
    required this.kind,
    required this.target,
    required this.targetSource,
    required this.x,
    required this.y,
    required this.amount,
    required this.detail,
    required this.screen,
  });

  /// The target of the interaction, read as a widget named by its type
  /// when the row names none, so that an interaction without a target
  /// still reads.
  AnalytikaTarget get fullTarget => AnalytikaTarget(label: target ?? '', source: targetSource ?? TargetSource.type);
}
