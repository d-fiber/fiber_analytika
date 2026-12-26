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

import 'package:fiber_analytika/src/model/screen_name.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:flutter/foundation.dart';

/// How long a screen took to show and to settle, over its visits, as
/// `Analytika.reports.slowScreens` gives it.
///
/// The time to the first frame runs from the push of the screen to the end
/// of its first frame. The time to a stable render runs from the arrival
/// of the screen to the end of the first frame of the first run of
/// [stableFrames] frames in a row that each fit in the budget of one frame
/// at the refresh rate of the display, the frames drawn before the arrival
/// left out. A screen that stops drawing before such a run ends, as a still
/// screen does once its transition is over, is stable from the first frame
/// of the run in progress when its visit ends. A visit with no frame within
/// the budget after its arrival has none.
@immutable
final class SlowScreen with Parity {
  /// How many frames in a row within the budget make a render stable.
  static const int stableFrames = 10;

  /// The screen.
  final ScreenName screen;

  /// How many visits were read.
  final int visits;

  /// How many frames were drawn during them.
  final int frames;

  /// How many frames over the budget were drawn while the screen was
  /// visible.
  final int slowFrames;

  /// The average time from a push to the first frame, `null` when the
  /// screen was never pushed.
  final Duration? averageFirstFrame;

  /// The average time from the arrival to a stable render, over the visits
  /// that reached one.
  final Duration? averageStableRender;

  /// The longest time from the arrival to a stable render.
  final Duration? worstStableRender;

  /// The rendering of [screen] over [visits].
  const SlowScreen({
    required this.screen,
    required this.visits,
    required this.frames,
    required this.slowFrames,
    this.averageFirstFrame,
    this.averageStableRender,
    this.worstStableRender,
  });

  /// The slow frames per visit, 0 without visits.
  double get slowFramesPerVisit => visits == 0 ? 0 : slowFrames / visits;

  @override
  void props(ParityProps props) => props
    ..value(name: 'screen', value: screen)
    ..value(name: 'visits', value: visits)
    ..value(name: 'frames', value: frames)
    ..value(name: 'slowFrames', value: slowFrames)
    ..value(name: 'averageFirstFrame', value: averageFirstFrame)
    ..value(name: 'averageStableRender', value: averageStableRender)
    ..value(name: 'worstStableRender', value: worstStableRender);
}
