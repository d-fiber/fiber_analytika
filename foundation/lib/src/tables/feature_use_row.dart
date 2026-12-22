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

import 'package:fiber_analytika/src/model/adoption/feature_kind.dart';
import 'package:fiber_analytika/src/model/adoption/feature_name.dart';
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/tables/session_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// The uses of one named feature in one session: a row of
/// `analytika_feature_uses`, deleted with its session, so that the
/// adoption of a feature never outlives the retention.
@Table(name: 'feature_uses', primaryKey: ['sessionId', 'kind', 'name'], isWithoutRowId: true)
final class FeatureUseRow {
  /// The session it was used in.
  @References(table: SessionRow, onDelete: OnChange.cascade)
  final SessionId sessionId;

  /// What names the feature.
  final FeatureKind kind;

  /// The feature.
  final FeatureName name;

  /// How many times it was used in the session.
  final int uses;

  /// When it was first used in the session.
  final DateTime firstAt;

  /// When it was last used in the session.
  final DateTime lastAt;

  /// The row of the feature [name] of [kind] in the session [sessionId].
  const FeatureUseRow({
    required this.sessionId,
    required this.kind,
    required this.name,
    required this.uses,
    required this.firstAt,
    required this.lastAt,
  });
}
