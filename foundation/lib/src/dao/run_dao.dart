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

import 'package:fiber_analytika/gen/database/tables.g.dart';
import 'package:fiber_analytika/src/dao/analytika_dao.dart';
import 'package:fiber_analytika/src/model/run/analytika_run_ending.dart';
import 'package:fiber_analytika/src/model/run/analytika_run_id.dart';
import 'package:fiber_analytika/src/model/run/run_app.dart';
import 'package:fiber_analytika/src/model/run/run_device.dart';
import 'package:fiber_analytika/src/model/run/run_start.dart';
import 'package:fiber_analytika/src/model/run/run_statistics.dart';
import 'package:fiber_analytika/src/model/run/run_totals.dart';
import 'package:fiber_analytika/src/model/screen_exit.dart';
import 'package:fiber_analytika/src/tables/run_change_row.dart';
import 'package:fiber_analytika/src/tables/run_row.dart';

/// The reads and writes of the runs: their rows, their totals and their
/// changes.
///
/// A change and the totals it moved are written in one transaction, so
/// that a read never sees one without the other, and a run the system
/// stopped keeps every total written so far.
///
/// ```dart
/// final id = daos.runs.insert(
///   startedAt: DateTime.utc(2026, 11, 30),
///   isForeground: true,
///   app: const RunApp(buildMode: AnalytikaBuildMode.release),
///   device: const RunDevice(platform: RunPlatform.android),
///   start: RunStart(
///     localTime: DateTime(2026, 11, 30, 9),
///     utcOffset: const Duration(hours: 1),
///   ),
/// );
/// daos.runs.find(id)?.ending; // AnalytikaRunEnding.running
/// ```
final class RunDao extends AnalytikaDao {
  /// The DAO of the runs of [tables].
  RunDao(super.tables);

  /// Closes the runs the system stopped, and returns whether there was one.
  ///
  /// Each run still running ends at the last time it was written, in the
  /// background or in the foreground as it was then, and the visits left
  /// open by a run stopped in the background end there, all in one
  /// transaction.
  bool closeStopped() {
    final stopped = tables.runs.where((r) => r.ending.eq(AnalytikaRunEnding.running)).get();
    if (stopped.isEmpty) return false;
    tables.transaction(() {
      for (final run in stopped) {
        if (!run.isForeground) {
          _closeVisitsOf(run);
        }
        tables.runs
            .updateByKey(
              key: run.id,
              values: (o) => o
                ..endedAt(run.lastSeenAt)
                ..ending(
                  run.isForeground ? AnalytikaRunEnding.stoppedInForeground : AnalytikaRunEnding.stoppedInBackground,
                ),
            )
            .orThrow();
      }
    });
    return true;
  }

  /// Adds a run started at [startedAt], and returns its id.
  AnalytikaRunId insert({
    required DateTime startedAt,
    required bool isForeground,
    required RunApp app,
    required RunDevice device,
    required RunStart start,
  }) => tables.runs
      .insert(
        RunRowDraft(
          startedAt: startedAt,
          ending: AnalytikaRunEnding.running,
          lastSeenAt: startedAt,
          isForeground: isForeground,
          app: app,
          device: device,
          start: start,
        ),
      )
      .orThrow()
      .id;

  /// Writes the app and the device of the run [id], once the platform
  /// described them.
  void describe({required AnalytikaRunId id, required RunApp app, required RunDevice device}) => tables.runs
      .updateByKey(
        key: id,
        values: (o) => o
          ..app(app)
          ..device(device),
      )
      .orThrow();

  /// Writes the start of the run [id], once a first report filled it.
  void writeStart({required AnalytikaRunId id, required RunStart start}) =>
      tables.runs.updateByKey(key: id, values: (o) => o.start(start)).orThrow();

  /// Writes [changes] and the [totals] they moved for the run [id], seen
  /// at [at], in one transaction.
  ///
  /// The duration of [totals] is not written: a read computes it from the
  /// start of the run and the last time it was seen.
  void record({
    required AnalytikaRunId id,
    required DateTime at,
    required bool isForeground,
    required RunTotals totals,
    List<RunChangeRowDraft> changes = const [],
  }) => tables.transaction(() {
    tables.runChanges.insertAll(changes).orThrow();
    tables.runs
        .updateByKey(
          key: id,
          values: (o) => o
            ..lastSeenAt(at)
            ..isForeground(isForeground)
            ..activeTime(totals.activeTime)
            ..batteryConsumed(totals.batteryConsumed)
            ..chargingTime(totals.chargingTime)
            ..networkChanges(totals.networkChanges)
            ..offlineTime(totals.offlineTime)
            ..lifecycleSwitches(totals.lifecycleSwitches),
        )
        .orThrow();
  });

  /// Ends the run [id] at [at] as [ending].
  void end({required AnalytikaRunId id, required DateTime at, required AnalytikaRunEnding ending}) => tables.runs
      .updateByKey(
        key: id,
        values: (o) => o
          ..endedAt(at)
          ..lastSeenAt(at)
          ..ending(ending),
      )
      .orThrow();

  /// The runs kept, the latest first.
  List<RunRow> latestFirst() => tables.runs.order(column: (r) => r.id, isDescending: true).get();

  /// The run [id], `null` when no run has it.
  RunRow? find(AnalytikaRunId id) => tables.runs.find(id);

  /// The changes of the run [id], in their order.
  List<RunChangeRow> changesOf(AnalytikaRunId id) =>
      tables.runChanges.where((c) => c.runId.eq(id)).order(column: (c) => c.id).get();

  /// The changes of the stored [kind] of the run [run] from [from], and up
  /// to [to] when it is given, in their order.
  List<RunChangeRow> changesBetween({
    required AnalytikaRunId run,
    required String kind,
    required DateTime from,
    required DateTime? to,
  }) => tables.runChanges
      .where((c) {
        c
          ..runId.eq(run)
          ..kind.eq(kind)
          ..at.gte(from);
        if (to != null) {
          c.at.lte(to);
        }
        return c;
      })
      .order(column: (c) => c.id)
      .get();

  /// The statistics of every run kept.
  RunStatistics statistics() => tables.usageSql.runStatistics()!;

  void _closeVisitsOf(RunRow run) {
    final sessions = tables.sessions.where((s) => s.runId.eq(run.id)).select((s) => s.id).get();
    if (sessions.isEmpty) return;
    tables.screenVisits
        .where(
          (v) => v
            ..exit.isNull()
            ..sessionId.isIn(sessions),
        )
        .update(
          (o) => o
            ..exit(ScreenExit.background)
            ..closedAt(run.lastSeenAt),
        )
        .orThrow();
  }
}
