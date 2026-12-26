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
import 'package:fiber_services_analytika/src/model/funnel/funnel.dart';
import 'package:fiber_services_analytika/src/model/funnel/funnel_report.dart';
import 'package:fiber_services_analytika/src/read/analytika_observable.dart';
import 'package:fiber_services_analytika/src/read/read_equality.dart';
import 'package:fiber_services_analytika/src/track/analytika_track.dart';
import 'package:meta/meta.dart';

/// The conversion of a path through events of `@Analytics` groups, read
/// with `analytika.funnel`: the report of each step, and the [rate] of the
/// whole path.
///
/// ```dart
/// final checkout = analytika.funnel(steps: [analytika.payment.checkoutStarted, analytika.payment.succeeded]);
///
/// checkout.rate.value;                         // 0.42
/// checkout.value.steps.last.reached;           // 21
/// ```
///
/// A session reaches a step when it sent every step before it, then this
/// one, in this order. The steps are events only: a path through screens
/// or taps is read with `Analytika.reports.funnel`. A funnel reads again
/// when an event or a session is written, and never on a screen or a tap.
final class AnalytikaFunnel extends AnalytikaObservable<FunnelReport> {
  static const List<AnalytikaTable> _tables = [AnalytikaTable.events, AnalytikaTable.sessions];

  /// The funnel read.
  final Funnel funnel;

  /// The funnel through [steps], in order, each next one reached within
  /// [within] of the first when given.
  @internal
  AnalytikaFunnel({required List<AnalytikaTrack> steps, Duration? within})
    : this._(Funnel(steps: steps.map((step) => FunnelStep.event(step.name)).toList(), within: within));

  AnalytikaFunnel._(this.funnel)
    : super.query(read: (queries) => queries.funnels.report(funnel), same: ReadEqualities.values(), tables: _tables);

  /// The share of the sessions that reached the first step and then the
  /// last one, from 0 to 1: 0 when no session reached the first step, or
  /// when there is no step.
  AnalytikaObservable<double> get rate => AnalytikaObservable.query(
    read: (queries) => queries.funnels.report(funnel).steps.lastOrNull?.conversion ?? 0,
    same: ReadEqualities.values(),
    tables: _tables,
  );
}
