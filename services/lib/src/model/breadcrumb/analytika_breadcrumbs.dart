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

import 'package:fiber_parity/fiber_parity.dart';
import 'package:fiber_services_analytika/src/model/breadcrumb/screen_breadcrumb.dart';
import 'package:fiber_services_analytika/src/model/breadcrumb/tap_breadcrumb.dart';
import 'package:flutter/foundation.dart';

/// What the user did just before now: the last screens and the last taps,
/// the oldest first, as `Analytika.breadcrumbs.latest` gives them.
///
/// It holds names and times only: never what the user typed, what a screen
/// showed, or where a tap landed. Attached to an error log, it tells what
/// led to the error.
///
/// ```dart
/// final trail = Analytika.breadcrumbs.latest(5).value;
/// for (final screen in trail.screens) {
///   print('${screen.openedAt} ${screen.screen}');
/// }
/// ```
@immutable
final class AnalytikaBreadcrumbs with Parity {
  /// No breadcrumb, as before the first session.
  static const AnalytikaBreadcrumbs none = AnalytikaBreadcrumbs(screens: [], taps: []);

  /// The last screens visited, the oldest first, across sessions and runs.
  final List<ScreenBreadcrumb> screens;

  /// The last taps, double taps, long presses and dead taps, the oldest
  /// first, across sessions and runs.
  final List<TapBreadcrumb> taps;

  /// The breadcrumbs of [screens] and [taps].
  const AnalytikaBreadcrumbs({required this.screens, required this.taps});

  /// Whether there is no breadcrumb at all.
  bool get isEmpty => screens.isEmpty && taps.isEmpty;

  /// The breadcrumbs as JSON, such as the data an error log carries.
  Map<String, Object?> toJson() => {
    'screens': screens.map((screen) => screen.toJson()).toList(),
    'taps': taps.map((tap) => tap.toJson()).toList(),
  };

  @override
  void props(ParityProps props) => props
    ..value(name: 'screens', value: screens)
    ..value(name: 'taps', value: taps);
}
