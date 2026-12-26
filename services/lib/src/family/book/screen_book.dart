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
import 'package:fiber_observable/fiber_observable.dart';
import 'package:fiber_services_analytika/src/family/book/current_visit_observable.dart';
import 'package:fiber_services_analytika/src/model/frustration/screen_frustration.dart';
import 'package:fiber_services_analytika/src/model/heatmap/tap_heatmap.dart';
import 'package:fiber_services_analytika/src/model/screen_performance.dart';
import 'package:fiber_services_analytika/src/model/screen_stats.dart';
import 'package:fiber_services_analytika/src/model/screen_visit.dart';
import 'package:fiber_services_analytika/src/model/section_stats.dart';
import 'package:fiber_services_analytika/src/read/analytika_observable.dart';
import 'package:fiber_services_analytika/src/read/read_equality.dart';
import 'package:flutter/foundation.dart';

/// The screens, reached through `Analytika.screens`: the visit in
/// progress, the visits of each session, what each screen and each of its
/// sections add up to, and the performance of each screen.
///
/// ```dart
/// final visit = Analytika.screens.current.value;
/// Analytika.screens.current.taps.stream.listen(showTaps);
/// final home = Analytika.screens.key(const ScreenName('/')).value;
/// final sections = Analytika.screens.sections(const ScreenName('/')).value;
/// final path = Analytika.screens.visits(sessionId).value;
/// final score = Analytika.screens.frustration(const ScreenName('/')).value;
/// final heatmap = Analytika.screens.heatmap(const ScreenName('/')).value;
/// ```
///
/// The counters of the visit in progress are written as they change, so
/// these reads, and their streams, follow it live. Their `value` throws an
/// `AnalytikaException` before `Analytika.initialize()`, and their `stream`
/// gives it as an error.
final class ScreenBook {
  static const List<AnalytikaTable> _tables = [AnalytikaTable.visits];
  static final ObservableEquality<List<ScreenVisit>> _sameVisits = ReadEqualities.listsBy((visit) => visit.toJson());

  /// The screens of `Analytika.screens`, which is how an app reaches them.
  @internal
  const ScreenBook.internal();

  /// The visit in progress, `null` while none is recorded, with its
  /// counters up to now.
  CurrentVisitObservable get current => CurrentVisitObservable.internal();

  /// The visits of screens of the session [session], in their order: the
  /// path of the session, empty when no session has this id.
  AnalytikaObservable<List<ScreenVisit>> visits(SessionId session) => AnalytikaObservable.query(
    read: (queries) => queries.visits.ofSession(session),
    same: _sameVisits,
    tables: _tables,
  );

  /// What the visits of [screen] add up to: their count, their visible
  /// time, their taps, their scroll, their errors and how they ended.
  AnalytikaObservable<ScreenStats> key(ScreenName screen) => AnalytikaObservable.query(
    read: (queries) => queries.visits.statsOf(screen),
    same: ReadEqualities.values(),
    tables: _tables,
  );

  /// How often each section of [screen] was seen over its visits, the
  /// most seen first.
  AnalytikaObservable<List<SectionStats>> sections(ScreenName screen) => AnalytikaObservable.query(
    read: (queries) => queries.visits.sectionStatsOf(screen),
    same: listEquals,
    tables: _tables,
  );

  /// How much the visits of [screen] frustrated the user, as
  /// `FrustrationScore` weighs the signs, the visit in progress included.
  AnalytikaObservable<ScreenFrustration> frustration(ScreenName screen) => AnalytikaObservable.query(
    read: (queries) => queries.insights.frustration(screen),
    same: ReadEqualities.values(),
    tables: _tables,
  );

  /// Where the taps of [screen] landed, counted on the grid of
  /// `TapHeatmap`, to draw a heatmap over the screen.
  AnalytikaObservable<TapHeatmap> heatmap(ScreenName screen) => AnalytikaObservable.query(
    read: (queries) => queries.insights.heatmap(screen),
    same: ReadEqualities.values(),
    tables: const [AnalytikaTable.interactions],
  );

  /// The janky frames, the time to the first frame, the errors and the
  /// retries of each screen visited, the screen with the most janky frames
  /// first.
  AnalytikaObservable<List<ScreenPerformance>> get performance => AnalytikaObservable.query(
    read: (queries) => queries.visits.performance(),
    same: listEquals,
    tables: const [AnalytikaTable.visits, AnalytikaTable.interactions],
  );
}
