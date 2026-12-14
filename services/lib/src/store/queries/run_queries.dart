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
import 'package:fiber_services_analytika/src/model/run/analytika_run.dart';
import 'package:fiber_services_analytika/src/model/run/run_change.dart';
import 'package:meta/meta.dart';

/// The reads of the runs: their rows, their totals and their changes.
///
/// The totals are read as the row keeps them: the read of the analytics
/// first writes the time that ran since the last write, so a run in
/// progress is read up to now, and a run the system stopped up to the last
/// time it was written.
@internal
final class RunQueries {
  final RunDao _dao;

  /// The reads of the runs of [daos].
  RunQueries(AnalytikaDaos daos) : _dao = daos.runs;

  /// The runs kept, the latest first.
  List<AnalytikaRun> all() => [for (final row in _dao.latestFirst()) _runOf(row)];

  /// The run [id], `null` when no run has it.
  AnalytikaRun? byId(AnalytikaRunId id) => switch (_dao.find(id)) {
    final row? => _runOf(row),
    null => null,
  };

  /// The changes of the run [id], in their order.
  List<RunChange> timeline(AnalytikaRunId id) => [
    for (final row in _dao.changesOf(id))
      if (RunChange.fromStored(kind: row.kind, value: row.value, at: row.at) case final change?) change,
  ];

  /// The statistics of every run kept.
  RunStatistics statistics() => _dao.statistics();

  static AnalytikaRun _runOf(RunRow row) {
    final duration = (row.endedAt ?? row.lastSeenAt).difference(row.startedAt);
    return AnalytikaRun(
      id: row.id,
      startedAt: row.startedAt,
      endedAt: row.endedAt,
      ending: row.ending,
      app: row.app,
      device: row.device,
      start: row.start,
      totals: RunTotals(
        duration: duration.isNegative ? Duration.zero : duration,
        activeTime: row.activeTime,
        batteryConsumed: row.batteryConsumed,
        chargingTime: row.chargingTime,
        networkChanges: row.networkChanges,
        offlineTime: row.offlineTime,
        lifecycleSwitches: row.lifecycleSwitches,
      ),
    );
  }
}
