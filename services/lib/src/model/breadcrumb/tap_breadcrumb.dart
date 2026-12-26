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

/// A tap of the user made lately, with what it landed on, in
/// `AnalytikaBreadcrumbs`: never where it landed nor any text.
@immutable
final class TapBreadcrumb with Parity {
  /// When it was made, in UTC.
  final DateTime at;

  /// What kind of tap it was.
  final TapKind kind;

  /// The widget it landed on, as the analytics named it.
  final AnalytikaTarget target;

  /// The screen it was made on, `null` when no visit was recorded.
  final ScreenName? screen;

  /// A tap of [kind] on [target] at [at].
  const TapBreadcrumb({required this.at, required this.kind, required this.target, this.screen});

  /// The breadcrumb as JSON.
  Map<String, Object?> toJson() => withoutNulls({
    'at': at.toIso8601String(),
    'kind': kind.name,
    'target': target.label,
    'targetSource': target.source.name,
    'screen': screen?.value,
  });

  @override
  void props(ParityProps props) => props
    ..value(name: 'at', value: at)
    ..value(name: 'kind', value: kind)
    ..value(name: 'target', value: target)
    ..value(name: 'screen', value: screen);
}
