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
import 'package:flutter/foundation.dart';

/// How much one named feature of the app is used, as
/// `Analytika.reports.adoption` gives it.
///
/// The counts and the times cover the sessions kept: a use goes with its
/// session once the retention deletes it.
@immutable
final class FeatureAdoption with Parity {
  /// What the feature is.
  final FeatureKind kind;

  /// Its name.
  final FeatureName name;

  /// How many times it was used: tapped, or seen during a visit.
  final int uses;

  /// How many sessions used it at least once.
  final int sessions;

  /// [sessions] out of the sessions kept, from 0 to 1.
  final double share;

  /// When it was first used in the sessions kept, in UTC.
  final DateTime firstUsedAt;

  /// When it was last used, in UTC.
  final DateTime lastUsedAt;

  /// The adoption of the feature [name] of [kind].
  const FeatureAdoption({
    required this.kind,
    required this.name,
    required this.uses,
    required this.sessions,
    required this.share,
    required this.firstUsedAt,
    required this.lastUsedAt,
  });

  /// The adoption as JSON, for the export.
  Map<String, Object?> toJson() => withoutNulls({
    'kind': kind.name,
    'name': name.value,
    'uses': uses,
    'sessions': sessions,
    'share': share,
    'firstUsedAt': firstUsedAt.toIso8601String(),
    'lastUsedAt': lastUsedAt.toIso8601String(),
  });

  @override
  void props(ParityProps props) => props
    ..value(name: 'kind', value: kind)
    ..value(name: 'name', value: name)
    ..value(name: 'uses', value: uses)
    ..value(name: 'sessions', value: sessions)
    ..value(name: 'share', value: share)
    ..value(name: 'firstUsedAt', value: firstUsedAt)
    ..value(name: 'lastUsedAt', value: lastUsedAt);
}
