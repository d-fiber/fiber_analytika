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

import 'package:clock/clock.dart';
import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_services_analytika/src/analytika_state.dart';
import 'package:fiber_services_analytika/src/model/adoption/feature_adoption.dart';
import 'package:fiber_services_analytika/src/model/analytika_indicators.dart';
import 'package:fiber_services_analytika/src/model/exit/exit_screen.dart';
import 'package:fiber_services_analytika/src/model/funnel/funnel.dart';
import 'package:fiber_services_analytika/src/model/funnel/funnel_report.dart';
import 'package:fiber_services_analytika/src/model/journey/journey.dart';
import 'package:fiber_services_analytika/src/model/journey/journey_query.dart';
import 'package:fiber_services_analytika/src/model/journey/screen_transition.dart';
import 'package:fiber_services_analytika/src/model/usage/retention_report.dart';
import 'package:fiber_services_analytika/src/read/analytika_observable.dart';
import 'package:fiber_services_analytika/src/read/read_equality.dart';
import 'package:flutter/foundation.dart';

/// What is computed from the analytics, reached through
/// `Analytika.reports`: the indicators, the funnels, the time to a first
/// event, the journeys, the retention, the exit screens, the slow screens
/// and the adoption of the features.
///
/// ```dart
/// final indicators = Analytika.reports.indicators.value;
/// final report = Analytika.reports.funnel(firstSave).value;
/// Analytika.reports.timeToFirst(const AnalytikaEventName('cart_paid')).stream.listen(print);
/// final journeys = Analytika.reports.journeys(const JourneyQuery()).value;
/// final retention = Analytika.reports.retention.value;
/// ```
///
/// Their `value` throws an `AnalytikaException` before
/// `Analytika.initialize()`, and their `stream` gives it as an error.
final class ReportBook {
  static const List<AnalytikaTable> _paths = [AnalytikaTable.paths];

  /// The reports of `Analytika.reports`, which is how an app reaches them.
  @internal
  const ReportBook.internal();

  /// The indicators of use: sessions, active days, retention, use of the
  /// features, exit screens, screens by active time, rage and dead taps.
  AnalytikaObservable<AnalytikaIndicators> get indicators => AnalytikaObservable.query(
    read: (queries) => queries.indicators.at(now: clock.now().toUtc(), current: AnalytikaState.recorder?.sessionId),
    same: ReadEqualities.values(),
    tables: AnalytikaTable.values,
  );

  /// The conversion of [funnel] over the sessions kept: how many reached
  /// each step, how many dropped before it, and the time between steps.
  ///
  /// Its reads throw an `AnalytikaException` of code `invalidQuery` when the
  /// window of [funnel] is zero or negative.
  AnalytikaObservable<FunnelReport> funnel(Funnel funnel) => AnalytikaObservable.query(
    check: funnel.check,
    read: (queries) => queries.funnels.report(funnel),
    same: ReadEqualities.values(),
    tables: const [AnalytikaTable.sessions, AnalytikaTable.visits, AnalytikaTable.interactions, AnalytikaTable.events],
  );

  /// The most frequent journeys [query] takes: the sequences of screens
  /// visited in a row in a session, a screen visited twice in a row
  /// counted once, the one gone through by the most sessions first.
  ///
  /// ```dart
  /// final top = Analytika.reports
  ///     .journeys(const JourneyQuery(length: 3, limit: 5))
  ///     .value;
  /// ```
  ///
  /// Its reads throw an `AnalytikaException` of code `invalidQuery` when the
  /// length of [query] is outside 1 to `JourneyQuery.maxLength` or its
  /// limit is negative.
  AnalytikaObservable<List<Journey>> journeys(JourneyQuery query) => AnalytikaObservable.query(
    check: query.check,
    read: (queries) => queries.journeys.journeys(query),
    same: listEquals,
    tables: _paths,
  );

  /// The screens visited right after [screen] in the same session, the
  /// most frequent first, [screen] itself left out.
  AnalytikaObservable<List<ScreenTransition>> nextScreens(ScreenName screen) => AnalytikaObservable.query(
    read: (queries) => queries.journeys.nextScreens(screen),
    same: listEquals,
    tables: _paths,
  );

  /// The screens visited right before [screen] in the same session, the
  /// most frequent first, [screen] itself left out.
  AnalytikaObservable<List<ScreenTransition>> previousScreens(ScreenName screen) => AnalytikaObservable.query(
    read: (queries) => queries.journeys.previousScreens(screen),
    same: listEquals,
    tables: _paths,
  );

  /// How the user keeps coming back on this device: the first use, the day
  /// since it, the days used and the launches lately, the streaks, and
  /// whether the user came back on each `RetentionDay`.
  AnalytikaObservable<RetentionReport> get retention => AnalytikaObservable.query(
    read: (queries) => queries.usage.retention(clock.now().toUtc()),
    same: ReadEqualities.values(),
    tables: const [AnalytikaTable.sessions, AnalytikaTable.runs, AnalytikaTable.settings],
  );

  /// The screens the sessions ended on for good, and how they ended, the
  /// most frequent first: the current session, which has not ended, is
  /// left out.
  AnalytikaObservable<List<ExitScreen>> get exits => AnalytikaObservable.query(
    read: (queries) => queries.insights.exits(AnalytikaState.recorder?.sessionId),
    same: listEquals,
    tables: _paths,
  );

  /// How long each screen took to show and to settle, as `SlowScreen`
  /// defines it, the slowest to settle first, then the one with the most
  /// slow frames.
  AnalytikaObservable<List<SlowScreen>> get slowScreens => AnalytikaObservable.query(
    read: (queries) => queries.insights.slowScreens(),
    same: listEquals,
    tables: const [AnalytikaTable.visits],
  );

  /// How much each named feature is used in the sessions kept: the
  /// sections seen and the widgets named by a `Tracked` id or a key that
  /// were tapped, the one used by the most sessions first.
  AnalytikaObservable<List<FeatureAdoption>> get adoption => AnalytikaObservable.query(
    read: (queries) => queries.usage.adoption(),
    same: listEquals,
    tables: const [AnalytikaTable.sessions, AnalytikaTable.interactions, AnalytikaTable.visits],
  );

  /// The time from the first launch to the first [name] event, known
  /// while the first session is kept: `null` when it was not tracked, or
  /// once the retention or a clearing deleted the first session.
  AnalytikaObservable<Duration?> timeToFirst(AnalytikaEventName name) => AnalytikaObservable.query(
    read: (queries) => queries.events.timeToFirst(name),
    same: ReadEqualities.values(),
    tables: const [AnalytikaTable.events, AnalytikaTable.sessions, AnalytikaTable.settings],
  );
}
