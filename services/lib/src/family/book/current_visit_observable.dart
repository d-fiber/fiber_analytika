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
import 'package:fiber_services_analytika/src/analytika_state.dart';
import 'package:fiber_services_analytika/src/model/frustration/frustration_score.dart';
import 'package:fiber_services_analytika/src/model/screen_visit.dart';
import 'package:fiber_services_analytika/src/read/analytika_observable.dart';
import 'package:fiber_services_analytika/src/read/read_analytika.dart';
import 'package:fiber_services_analytika/src/read/read_equality.dart';
import 'package:meta/meta.dart';

/// The visit in progress, reached through `Analytika.screens.current`:
/// the whole visit, or one of its counters, each read live.
///
/// ```dart
/// Analytika.screens.current.taps.stream.listen(showTaps);
/// final visible = Analytika.screens.current.visibleTime.value;
/// ```
///
/// A counter is `null` while no visit is recorded. A stream adds a value
/// only when it changed.
final class CurrentVisitObservable extends AnalytikaObservable<ScreenVisit?> {
  static const List<AnalytikaTable> _tables = [AnalytikaTable.visits];

  /// The read of `Analytika.screens.current`.
  @internal
  CurrentVisitObservable.internal()
    : super.stored(read: _read, same: ReadEqualities.nullableBy((visit) => visit.toJson()), tables: _tables);

  /// The taps, double taps and long presses of the visit.
  AnalytikaObservable<int?> get taps => _counter((visit) => visit.taps);

  /// The dead taps of the visit.
  AnalytikaObservable<int?> get deadTaps => _counter((visit) => visit.deadTaps);

  /// The bursts of rage taps of the visit.
  AnalytikaObservable<int?> get rageTaps => _counter((visit) => visit.rageTaps);

  /// The deepest vertical scroll of the visit, from 0 to 100.
  AnalytikaObservable<int?> get maxScrollPercent => _counter((visit) => visit.maxScrollPercent);

  /// The sections the visit saw.
  AnalytikaObservable<int?> get sectionsSeen => _counter((visit) => visit.sectionsSeen);

  /// The snack bars and the errors under text fields of the visit.
  AnalytikaObservable<int?> get errorsShown => _counter((visit) => visit.snackBars + visit.fieldErrors);

  /// The visible time of the visit, up to the last write: a change of the
  /// visit, a trip to the background, or a read.
  AnalytikaObservable<Duration?> get visibleTime => _counter((visit) => visit.visibleTime);

  /// The signs of frustration of the visit, as `FrustrationScore` weighs
  /// them: a quick back counts once the visit ended.
  AnalytikaObservable<FrustrationScore?> get frustration => _counter((visit) => visit.frustration);

  static ScreenVisit? _read() => readAnalytika(
    read: (queries) {
      final id = AnalytikaState.isInitialized.value ? AnalytikaLink.visitId : null;
      return id == null ? null : queries.visits.byId(id);
    },
  );

  static AnalytikaObservable<T?> _counter<T extends Object>(T? Function(ScreenVisit visit) value) =>
      AnalytikaObservable.stored(
        read: () => switch (_read()) {
          final visit? => value(visit),
          null => null,
        },
        same: ReadEqualities.values(),
        tables: _tables,
      );
}
