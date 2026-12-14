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

import 'package:fiber_analytika/src/model/analytika_target.dart';
import 'package:fiber_analytika/src/model/interaction_kind.dart';
import 'package:fiber_analytika/src/model/screen_name.dart';
import 'package:fiber_analytika/src/model/target_source.dart';
import 'package:fiber_database/fiber_database.dart';

/// A tap of one finger, dead or not, with the screen of the visit it happened on: a row
/// of the view `analytika_tap_lines`, which the breadcrumbs read from the
/// last one backwards.
///
/// The unary `+` on the kind in the view makes the database read the
/// interactions from the last one and stop at the limit, rather than sort
/// every tap.
@DatabaseView(
  name: 'tap_lines',
  query:
      'SELECT interactions.id AS id, interactions.at AS at, '
      'interactions.kind AS kind, interactions.target AS target, '
      'interactions.target_source AS target_source, '
      'visits.screen AS screen FROM analytika_interactions AS interactions '
      'LEFT JOIN analytika_screen_visits AS visits '
      'ON visits.id = interactions.visit_id '
      'WHERE +interactions.kind IN '
      "('tap', 'doubleTap', 'longPress', 'deadTap')",
)
final class TapLine {
  /// The key of the interaction, in the order of the interactions.
  final int id;

  /// When it happened.
  final DateTime at;

  /// What kind of tap it is.
  final InteractionKind kind;

  /// The label of the widget tapped.
  final String? target;

  /// Where [target] comes from.
  final TargetSource? targetSource;

  /// The screen it happened on, `null` outside of any visit.
  final ScreenName? screen;

  /// The line of a tap.
  const TapLine({
    required this.id,
    required this.at,
    required this.kind,
    required this.target,
    required this.targetSource,
    required this.screen,
  });

  /// The widget tapped, read as a widget named by its type when the row
  /// names none.
  AnalytikaTarget get fullTarget => AnalytikaTarget(label: target ?? '', source: targetSource ?? TargetSource.type);
}
