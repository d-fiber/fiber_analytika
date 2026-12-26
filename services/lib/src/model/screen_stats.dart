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
import 'package:fiber_services_analytika/src/model/frustration/frustration_score.dart';
import 'package:flutter/foundation.dart';

/// What the visits of one screen add up to, the visit in progress
/// included as far as it went.
@immutable
final class ScreenStats with Parity {
  /// The screen.
  final ScreenName screen;

  /// How many visits it had.
  final int visits;

  /// How long it was visible over every visit: on top, the app in the
  /// foreground, and no dialog or sheet over it.
  final Duration visibleTime;

  /// How many taps, double taps and long presses it had.
  final int taps;

  /// How many taps on nothing that reacts it had.
  final int deadTaps;

  /// How many bursts of rage taps it had.
  final int rageTaps;

  /// How many snack bars it showed.
  final int snackBars;

  /// How many times an error appeared under one of its text fields.
  final int fieldErrors;

  /// How many sections its visits saw, a section counted once per visit.
  final int sectionsSeen;

  /// How many of its visits ended each way, the visits in progress left
  /// out.
  final Map<ScreenExit, int> exits;

  /// The signs of frustration of its visits added up, as
  /// `FrustrationScore` weighs them.
  final FrustrationScore frustration;

  /// The average of the deepest vertical scroll of each visit that
  /// scrolled, from 0 to 100, `null` when none did.
  final double? averageScrollDepth;

  /// The average visible time before the first tap, scroll or focus of a
  /// visit, over the visits that had one.
  final Duration? averageTimeToFirstInteraction;

  /// The statistics of [visits] visits of [screen].
  const ScreenStats({
    required this.screen,
    required this.visits,
    required this.visibleTime,
    required this.taps,
    required this.deadTaps,
    required this.rageTaps,
    required this.snackBars,
    required this.fieldErrors,
    required this.sectionsSeen,
    required this.exits,
    this.frustration = FrustrationScore.zero,
    this.averageScrollDepth,
    this.averageTimeToFirstInteraction,
  });

  /// The statistics of a screen never visited.
  factory ScreenStats.none(ScreenName screen) => ScreenStats(
    screen: screen,
    visits: 0,
    visibleTime: Duration.zero,
    taps: 0,
    deadTaps: 0,
    rageTaps: 0,
    snackBars: 0,
    fieldErrors: 0,
    sectionsSeen: 0,
    exits: const {},
  );

  /// The average visible time of a visit, `null` without visits.
  Duration? get averageVisibleTime => visits == 0 ? null : Duration(microseconds: visibleTime.inMicroseconds ~/ visits);

  @override
  void props(ParityProps props) => props
    ..value(name: 'screen', value: screen)
    ..value(name: 'visits', value: visits)
    ..value(name: 'visibleTime', value: visibleTime)
    ..value(name: 'taps', value: taps)
    ..value(name: 'deadTaps', value: deadTaps)
    ..value(name: 'rageTaps', value: rageTaps)
    ..value(name: 'snackBars', value: snackBars)
    ..value(name: 'fieldErrors', value: fieldErrors)
    ..value(name: 'sectionsSeen', value: sectionsSeen)
    ..value(name: 'exits', value: exits)
    ..value(name: 'frustration', value: frustration)
    ..value(name: 'averageScrollDepth', value: averageScrollDepth)
    ..value(name: 'averageTimeToFirstInteraction', value: averageTimeToFirstInteraction);
}
