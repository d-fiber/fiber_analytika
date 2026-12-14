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
import 'package:fiber_database/fiber_database.dart';

/// One named feature used: a row of `analytika_features`, with its uses,
/// its sessions and its times, kept apart from the sessions so that the
/// retention never deletes it.
@Table(name: 'features', primaryKey: ['kind', 'name'], isWithoutRowId: true)
final class FeatureRow {
  /// What names the feature.
  final FeatureKind kind;

  /// The feature.
  final FeatureName name;

  /// How many times it was used.
  final int uses;

  /// In how many sessions it was used.
  final int sessions;

  /// When it was first used.
  final DateTime firstAt;

  /// When it was last used.
  final DateTime lastAt;

  /// The last session it was used in, which tells whether a use starts a
  /// new session.
  final SessionId lastSession;

  /// The row of the feature [name] of [kind].
  const FeatureRow({
    required this.kind,
    required this.name,
    required this.uses,
    required this.sessions,
    required this.firstAt,
    required this.lastAt,
    required this.lastSession,
  });
}
