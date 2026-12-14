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

import 'package:fiber_app_analytika/src/capture/tap/rage_tap_options.dart';
import 'package:flutter/gestures.dart';
import 'package:meta/meta.dart';

/// Tells a tap from a double tap and a long press, and finds the bursts of
/// rage taps, from where and when each tap ended.
///
/// It only keeps the previous tap and the current burst, so it costs the
/// same on the hundredth tap as on the first.
@internal
final class TapClassifier {
  /// When a burst counts as rage taps.
  final RageTapOptions rage;
  Offset? _previousAt;
  Duration? _previousTime;
  Offset? _burstAt;
  Duration? _burstStart;
  int _burstTaps = 0;

  /// A classifier finding bursts as [rage] says.
  TapClassifier(this.rage);

  /// Whether the press ending now, held for [held], is a long press.
  static bool isLongPress(Duration held) => held >= kLongPressTimeout;

  /// Whether the tap at [position], ending at [time], comes close enough
  /// in time and place to the tap before it to make a double tap.
  bool isDoubleTap({required Offset position, required Duration time}) {
    final previousAt = _previousAt;
    final previousTime = _previousTime;
    _previousAt = position;
    _previousTime = time;
    if (previousAt == null || previousTime == null) return false;
    final isDouble = time - previousTime <= kDoubleTapTimeout && (position - previousAt).distance <= kDoubleTapSlop;
    if (isDouble) {
      _previousAt = null;
      _previousTime = null;
    }
    return isDouble;
  }

  /// The number of taps of the burst the tap at [position], ending at
  /// [time], completes, `null` when it completes none.
  ///
  /// A burst is counted once, when it reaches `RageTapOptions.taps`: the
  /// taps after it in the same burst return `null`.
  int? burst({required Offset position, required Duration time}) {
    final start = _burstStart;
    final anchor = _burstAt;
    if (start == null || anchor == null || time - start > rage.window || (position - anchor).distance > rage.radius) {
      _burstAt = position;
      _burstStart = time;
      _burstTaps = 1;
      return null;
    }
    _burstTaps++;
    return _burstTaps == rage.taps ? _burstTaps : null;
  }
}
