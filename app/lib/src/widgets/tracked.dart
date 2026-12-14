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

import 'package:fiber_analytika/recording.dart';
import 'package:flutter/widgets.dart';

/// Names the widget below it for the analytics: a tap on [child], or a
/// focus of a text field inside it, is recorded under [id].
///
/// Without it, a tap is named after the value of a `ValueKey`, a
/// `Semantics` label, or the type of the widget, in that order. An id
/// stays the same when the widget, its text or its language change, and
/// survives an obfuscated build, so the widgets a funnel or an indicator
/// counts get one:
///
/// ```dart
/// Tracked(
///   id: AppIds.pay,
///   child: FilledButton(onPressed: pay, child: const Text('Pay')),
/// );
/// ```
///
/// It adds nothing to the layout nor to the hit test. When several are
/// nested, the nearest [Tracked] above the widget hit names it.
final class Tracked extends StatelessWidget {
  /// The name of [child] in the analytics.
  final AnalytikaId id;

  /// The widget named.
  final Widget child;

  /// Names [child] with [id].
  const Tracked({required this.id, required this.child, super.key});

  @override
  Widget build(BuildContext context) => child;
}
