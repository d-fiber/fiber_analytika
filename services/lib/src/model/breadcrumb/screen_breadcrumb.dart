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

/// A screen the user saw lately, with its times, in
/// `AnalytikaBreadcrumbs`.
@immutable
final class ScreenBreadcrumb with Parity {
  /// The screen.
  final ScreenName screen;

  /// When its visit started, in UTC.
  final DateTime openedAt;

  /// When its visit ended, in UTC, `null` while it lasts or when the app
  /// stopped during it.
  final DateTime? closedAt;

  /// How its visit ended, `null` while it lasts or when the app stopped
  /// during it in the foreground.
  final ScreenExit? exit;

  /// The visit of [screen] opened at [openedAt].
  const ScreenBreadcrumb({required this.screen, required this.openedAt, this.closedAt, this.exit});

  /// The breadcrumb as JSON.
  Map<String, Object?> toJson() => withoutNulls({
    'screen': screen.value,
    'openedAt': openedAt.toIso8601String(),
    'closedAt': closedAt?.toIso8601String(),
    'exit': exit?.name,
  });

  @override
  void props(ParityProps props) => props
    ..value(name: 'screen', value: screen)
    ..value(name: 'openedAt', value: openedAt)
    ..value(name: 'closedAt', value: closedAt)
    ..value(name: 'exit', value: exit);
}
