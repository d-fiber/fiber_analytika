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
import 'package:fiber_services_analytika/src/model/run/run_change.dart';
import 'package:meta/meta.dart';

/// The writes of the runs through their DAO: their rows, their totals and
/// their changes, each telling the streams of the runs.
///
/// A change is kept as the text its [RunChange] gives, so the DAO keeps
/// rows without knowing what a change means.
@internal
final class RunWriter {
  final RunDao _dao;
  final AnalytikaFeed _feed;

  /// The writes of the runs of [daos], telling [_feed].
  RunWriter({required AnalytikaDaos daos, required this._feed}) : _dao = daos.runs;

  /// Closes the runs the system stopped, as `RunDao.closeStopped` does,
  /// telling the streams of the runs and the visits when there was one.
  void closeStopped() {
    if (_dao.closeStopped()) {
      _feed
        ..changed(AnalytikaTable.runs)
        ..changed(AnalytikaTable.visits);
    }
  }

  /// Adds a run started at [startedAt], and returns its id.
  AnalytikaRunId insertRun({
    required DateTime startedAt,
    required bool isForeground,
    required RunApp app,
    required RunDevice device,
    required RunStart start,
  }) {
    final id = _dao.insert(startedAt: startedAt, isForeground: isForeground, app: app, device: device, start: start);
    _feed.changed(AnalytikaTable.runs);
    return id;
  }

  /// Writes the app and the device of the run [id], once the platform
  /// described them.
  void describe({required AnalytikaRunId id, required RunApp app, required RunDevice device}) {
    _dao.describe(id: id, app: app, device: device);
    _feed.changed(AnalytikaTable.runs);
  }

  /// Writes the start of the run [id], once a first report filled it.
  void writeStart({required AnalytikaRunId id, required RunStart start}) {
    _dao.writeStart(id: id, start: start);
    _feed.changed(AnalytikaTable.runs);
  }

  /// Writes [changes] and the [totals] they moved for the run [id], seen
  /// at [at], in one transaction, and tells the streams when [isNotifying].
  void record({
    required AnalytikaRunId id,
    required DateTime at,
    required bool isForeground,
    required RunTotals totals,
    List<RunChange> changes = const [],
    bool isNotifying = true,
  }) {
    _dao.record(
      id: id,
      at: at,
      isForeground: isForeground,
      totals: totals,
      changes: changes
          .map(
            (change) => RunChangeRowDraft(runId: id, at: change.at, kind: change.storedKind, value: change.storedValue),
          )
          .toList(),
    );
    if (isNotifying) {
      _feed.changed(AnalytikaTable.runs);
    }
  }

  /// Ends the run [id] at [at] as [ending].
  void end({required AnalytikaRunId id, required DateTime at, required AnalytikaRunEnding ending}) {
    _dao.end(id: id, at: at, ending: ending);
    _feed.changed(AnalytikaTable.runs);
  }
}
