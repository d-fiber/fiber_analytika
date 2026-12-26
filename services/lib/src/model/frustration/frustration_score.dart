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

/// The signs that the user struggled on a screen, and the score they add
/// up to.
///
/// The score is a weighted sum of five signs:
///
/// `points = 3 × rageTaps + 1 × deadTaps + 2 × errors + 2 × quickBacks +
/// 2 × pingPongs`
///
/// - a burst of rage taps weighs the most, [rageTapWeight], as the
///   clearest sign of anger;
/// - a dead tap weighs the least, [deadTapWeight], since one can be a
///   slip of the finger;
/// - an error shown, a quick back and a ping-pong loop weigh
///   [errorWeight], [quickBackWeight] and [pingPongWeight]: each one says
///   the screen did not give what the user came for.
///
/// An error is one the app reported with `Analytika.interactions.errorShown`
/// or one that appeared under a text field. A quick back is a visit
/// visible less than [quickBackLimit] then closed by a back navigation. A
/// ping-pong is a visit that closes a loop of two screens, `A`, `B`, `A`, `B`
/// in a row in one session: it counts on the visit of `B` that closes it,
/// and each further step of the loop counts again.
///
/// ```dart
/// final score = Analytika.screens.current.frustration.value;
/// if ((score?.points ?? 0) >= 6) {
///   offerHelp();
/// }
/// ```
@immutable
final class FrustrationScore with Parity {
  /// The score of no sign at all.
  static const FrustrationScore zero = FrustrationScore(
    rageTaps: 0,
    deadTaps: 0,
    errors: 0,
    quickBacks: 0,
    pingPongs: 0,
  );

  /// The weight of a burst of rage taps.
  static const int rageTapWeight = 3;

  /// The weight of a dead tap.
  static const int deadTapWeight = 1;

  /// The weight of an error shown.
  static const int errorWeight = 2;

  /// The weight of a quick back.
  static const int quickBackWeight = 2;

  /// The weight of a ping-pong loop.
  static const int pingPongWeight = 2;

  /// The visible time under which a visit closed by a back navigation is a
  /// quick back, the limit excluded.
  static const Duration quickBackLimit = Duration(seconds: 2);

  /// How many bursts of rage taps.
  final int rageTaps;

  /// How many dead taps.
  final int deadTaps;

  /// How many errors shown, reported by the app or under a text field.
  final int errors;

  /// How many quick backs.
  final int quickBacks;

  /// How many visits closed a ping-pong loop.
  final int pingPongs;

  /// The score of the signs counted.
  const FrustrationScore({
    required this.rageTaps,
    required this.deadTaps,
    required this.errors,
    required this.quickBacks,
    required this.pingPongs,
  });

  /// The weighted sum of the signs, 0 or more.
  int get points =>
      rageTapWeight * rageTaps +
      deadTapWeight * deadTaps +
      errorWeight * errors +
      quickBackWeight * quickBacks +
      pingPongWeight * pingPongs;

  /// The score as JSON.
  Map<String, Object?> toJson() => withoutNulls({
    'rageTaps': rageTaps,
    'deadTaps': deadTaps,
    'errors': errors,
    'quickBacks': quickBacks,
    'pingPongs': pingPongs,
    'points': points,
  });

  @override
  void props(ParityProps props) => props
    ..value(name: 'rageTaps', value: rageTaps)
    ..value(name: 'deadTaps', value: deadTaps)
    ..value(name: 'errors', value: errors)
    ..value(name: 'quickBacks', value: quickBacks)
    ..value(name: 'pingPongs', value: pingPongs);
}
