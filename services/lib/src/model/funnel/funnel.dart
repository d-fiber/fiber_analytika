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
import 'package:fiber_services_analytika/src/error/analytika_exception.dart';
import 'package:flutter/foundation.dart';

/// A path the app wants the user to follow, as ordered steps, whose
/// conversion `Analytika.reports.funnel` reads from the recorded sessions.
///
/// A session reaches a step when it reaches every step before it, then
/// this one, in this order. The steps are screens, custom events or taps
/// on tracked widgets.
///
/// ```dart
/// final checkout = Funnel(steps: [
///   FunnelStep.screen(AppScreens.cart),
///   FunnelStep.tap(AppIds.checkout),
///   FunnelStep.event(const AnalytikaEventName('cart_paid')),
/// ]);
///
/// final report = Analytika.reports.funnel(checkout).value;
/// report.steps.last.conversion; // 0.42
/// ```
@immutable
final class Funnel with Parity {
  /// The steps, in the order the user is expected to reach them.
  final List<FunnelStep> steps;

  /// The longest time from the first step to each next one, above zero,
  /// `null` for the whole session.
  final Duration? within;

  /// A funnel of [steps], in order: a funnel without steps reports none.
  ///
  /// [within] limits the time from the first step to each next one. When
  /// the next step comes later, the funnel starts again from the latest
  /// first step before it, as a user who starts a checkout again: a step
  /// reached later than [within] after every first step does not count.
  /// Without it, a step counts anywhere later in the same session.
  const Funnel({required this.steps, this.within});

  /// Throws an [AnalytikaException] of code `invalidQuery` when [within]
  /// is zero or negative.
  @internal
  void check() {
    final within = this.within;
    if (within != null && within <= Duration.zero) {
      throw AnalytikaException.invalidQuery('the window is $within: give a duration above zero, or nothing.');
    }
  }

  @override
  void props(ParityProps props) => props
    ..value(name: 'steps', value: steps)
    ..value(name: 'within', value: within);
}

/// One step of a [Funnel]: a screen, a custom event or a tap.
@immutable
sealed class FunnelStep with Parity {
  const FunnelStep();

  /// The step reached by a visit of [screen].
  const factory FunnelStep.screen(ScreenName screen) = FunnelScreenStep;

  /// The step reached by a custom event named [name].
  const factory FunnelStep.event(AnalytikaEventName name) = FunnelEventStep;

  /// The step reached by a tap, a double tap or a long press on the
  /// widget tracked as [target].
  const factory FunnelStep.tap(AnalytikaId target) = FunnelTapStep;

  /// The step as text, for a chart or a log: `screen /cart`.
  String get label;
}

/// A step reached by a visit of a screen.
final class FunnelScreenStep extends FunnelStep {
  /// The screen to visit.
  final ScreenName screen;

  /// The step of [screen].
  const FunnelScreenStep(this.screen);

  @override
  String get label => 'screen ${screen.value}';

  @override
  void props(ParityProps props) => props.value(name: 'screen', value: screen);
}

/// A step reached by a custom event.
final class FunnelEventStep extends FunnelStep {
  /// The name of the event to track.
  final AnalytikaEventName name;

  /// The step of the events named [name].
  const FunnelEventStep(this.name);

  @override
  String get label => 'event ${name.value}';

  @override
  void props(ParityProps props) => props.value(name: 'name', value: name);
}

/// A step reached by a tap on a tracked widget.
final class FunnelTapStep extends FunnelStep {
  /// The id of the `Tracked` widget to tap.
  final AnalytikaId target;

  /// The step of the taps on [target].
  const FunnelTapStep(this.target);

  @override
  String get label => 'tap ${target.name}';

  @override
  void props(ParityProps props) => props.value(name: 'target', value: target);
}
