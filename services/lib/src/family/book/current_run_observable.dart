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
import 'package:fiber_services_analytika/src/model/run/analytika_run.dart';
import 'package:fiber_services_analytika/src/read/analytika_observable.dart';
import 'package:fiber_services_analytika/src/read/read_analytika.dart';
import 'package:fiber_services_analytika/src/read/read_equality.dart';
import 'package:meta/meta.dart';

/// The run of this launch, reached through `Analytika.runs.current`: the
/// whole run, or one of its totals, each read live.
///
/// ```dart
/// Analytika.runs.current.batteryConsumed.stream.listen(showBattery);
/// final offline = Analytika.runs.current.offlineTime.value;
/// ```
///
/// A total is `null` while no run is recorded. A stream adds a value only
/// when it changed: a point of battery consumed, a change of network, a
/// trip to the background.
final class CurrentRunObservable extends AnalytikaObservable<AnalytikaRun?> {
  static const List<AnalytikaTable> _tables = [AnalytikaTable.runs];

  /// The read of `Analytika.runs.current`.
  @internal
  CurrentRunObservable.internal()
    : super.stored(read: _read, same: ReadEqualities.nullableBy((run) => run.toJson()), tables: _tables);

  /// The totals of the run.
  AnalytikaObservable<RunTotals?> get totals => _total((totals) => totals);

  /// The points of battery the run consumed on battery.
  AnalytikaObservable<int?> get batteryConsumed => _total((totals) => totals.batteryConsumed);

  /// How many times the network changed during the run.
  AnalytikaObservable<int?> get networkChanges => _total((totals) => totals.networkChanges);

  /// How long the internet did not answer during the run, up to now.
  AnalytikaObservable<Duration?> get offlineTime => _total((totals) => totals.offlineTime);

  /// How long the app was in the foreground during the run, up to now.
  AnalytikaObservable<Duration?> get activeTime => _total((totals) => totals.activeTime);

  static AnalytikaRun? _read() => readAnalytika(
    read: (queries) {
      final id = AnalytikaState.recorder?.runs.runId;
      return id == null ? null : queries.runs.byId(id);
    },
  );

  static AnalytikaObservable<T?> _total<T extends Object>(T Function(RunTotals totals) value) =>
      AnalytikaObservable.stored(
        read: () => switch (_read()) {
          final run? => value(run.totals),
          null => null,
        },
        same: ReadEqualities.values(),
        tables: _tables,
      );
}
