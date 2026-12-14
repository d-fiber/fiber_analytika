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
import 'package:fiber_services_analytika/src/family/book/current_run_observable.dart';
import 'package:fiber_services_analytika/src/model/run/analytika_run.dart';
import 'package:fiber_services_analytika/src/model/run/run_change.dart';
import 'package:fiber_services_analytika/src/read/analytika_observable.dart';
import 'package:fiber_services_analytika/src/read/read_equality.dart';
import 'package:meta/meta.dart';

/// The runs, reached through `Analytika.runs`: one per launch of the app
/// with the analytics on, with the app, the device, what the device
/// did at the start, its changes, and totals kept up to date.
///
/// ```dart
/// Analytika.runs.current.batteryConsumed.stream.listen(showBattery);
/// if (Analytika.runs.current.value case final run?) {
///   final changes = Analytika.runs.timeline(run.id).value;
/// }
/// final perHour = Analytika.runs.statistics.value.batteryPerHour;
/// ```
///
/// A run lasts from the launch of the app to its end; a session ends after
/// a long time in the background, so a run can hold several sessions, each
/// pointing to its run. Their `value` throws an
/// `AnalytikaException` before `Analytika.initialize()`, and their `stream`
/// gives it as an error.
final class RunBook {
  static const List<AnalytikaTable> _tables = [AnalytikaTable.runs];
  static final ObservableEquality<List<AnalytikaRun>> _sameRuns = ReadEqualities.listsBy((run) => run.toJson());

  /// The runs of `Analytika.runs`, which is how an app reaches them.
  @internal
  const RunBook.internal();

  /// The run of this launch, `null` before `Analytika.initialize()`, with
  /// its totals up to now.
  CurrentRunObservable get current => CurrentRunObservable.internal();

  /// Every run kept, the latest first.
  AnalytikaObservable<List<AnalytikaRun>> get all =>
      AnalytikaObservable.query(read: (queries) => queries.runs.all(), same: _sameRuns, tables: _tables);

  /// The run [id], `null` when no run has it.
  AnalytikaObservable<AnalytikaRun?> byId(AnalytikaRunId id) => AnalytikaObservable.query(
    read: (queries) => queries.runs.byId(id),
    same: ReadEqualities.nullableBy((run) => run.toJson()),
    tables: _tables,
  );

  /// The changes of the run [id], in the order they happened, empty when
  /// no run has this id.
  AnalytikaObservable<List<RunChange>> timeline(AnalytikaRunId id) => AnalytikaObservable.query(
    read: (queries) => queries.runs.timeline(id),
    same: ReadEqualities.listsBy((change) => change.toJson()),
    tables: _tables,
  );

  /// What the runs kept say about the battery and the network, the
  /// current run counted up to now.
  AnalytikaObservable<RunStatistics> get statistics => AnalytikaObservable.query(
    read: (queries) => queries.runs.statistics(),
    same: ReadEqualities.values(),
    tables: _tables,
  );
}
