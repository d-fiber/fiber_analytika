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
import 'package:fiber_services_analytika/src/store/writers/event_writer.dart';
import 'package:fiber_services_analytika/src/store/writers/interaction_writer.dart';
import 'package:fiber_services_analytika/src/store/writers/run_writer.dart';
import 'package:fiber_services_analytika/src/store/writers/session_writer.dart';
import 'package:fiber_services_analytika/src/store/writers/settings_writer.dart';
import 'package:meta/meta.dart';

/// The writes of the analytics, one writer per family over the DAOs of the
/// data layer, and the deletions that cross them.
///
/// Each write that a read can see tells [feed] which part it changed, so
/// that the streams read again. The writes that only bring the running
/// session and visit up to now before a read, `SessionWriter.touch` and
/// `VisitWriter.write` without `notify`, tell nothing, so that a read
/// never makes a stream read again. The setups of the device and the
/// insights are written in the transaction of the visit, the tap or the
/// section they come from, so they are written by their DAO straight away
/// and tell nothing of their own.
@internal
final class AnalytikaStore {
  /// The DAOs of the analytics, which [close] releases with their lease.
  final AnalytikaDaos daos;

  /// What tells the streams of the reads which parts were written.
  final AnalytikaFeed feed = AnalytikaFeed();

  /// The writes of the settings and of the days of use.
  late final SettingsWriter settings = SettingsWriter(daos: daos, feed: feed);

  /// The rows of the setups of the device.
  late final ContextDao contexts = daos.contexts;

  /// The writes of the sessions.
  late final SessionWriter sessions = SessionWriter(daos: daos, feed: feed);

  /// The writes the screens of the app make, with the setup of the device
  /// that [context] gives, told to the same [feed] as the writes here.
  ScreenRecords screenRecords(AnalytikaContext Function() context) =>
      DaoScreenRecords(daos: daos, feed: feed, context: context);

  /// The writes of the interactions.
  late final InteractionWriter interactions = InteractionWriter(daos: daos, feed: feed);

  /// The writes of the custom events.
  late final EventWriter events = EventWriter(daos: daos, feed: feed);

  /// The writes of the heatmaps, the adoption and the replays.
  late final InsightDao insights = daos.insights;

  /// The writes of the runs.
  late final RunWriter runs = RunWriter(daos: daos, feed: feed);

  /// The store over [daos].
  AnalytikaStore(this.daos);

  /// Runs [write] in one transaction, so that the rows it writes are one
  /// commit.
  void inTransaction(void Function() write) => daos.transaction(write);

  /// How far after the time of a purge a row may be dated and still be
  /// kept: a row dated later was written while the clock of the device
  /// was ahead, and could otherwise outlive the retention.
  static const Duration futureTolerance = MonotonicClock.maxStepBack;

  /// The purge of the retention at [now]: deletes the sessions started
  /// more than [retention] before it or more than [futureTolerance] after
  /// it, with their visits, interactions and events, the runs dated the
  /// same way other than [keepRun], and the contexts no row uses any more.
  void purge({required DateTime now, required Duration retention, AnalytikaRunId? keepRun}) =>
      _delete(keep: null, keepRun: keepRun, before: now.subtract(retention), after: now.add(futureTolerance));

  /// Deletes the sessions started before [before], every session when it
  /// is `null`, other than [keep], with their visits, interactions and
  /// events, the runs started before it other than [keepRun] with their
  /// changes, and the contexts no row uses any more, and returns how many
  /// sessions it deleted.
  int deleteSessions({required SessionId? keep, AnalytikaRunId? keepRun, DateTime? before}) =>
      _delete(keep: keep, keepRun: keepRun, before: before);

  int _delete({required SessionId? keep, AnalytikaRunId? keepRun, DateTime? before, DateTime? after}) {
    final purged = daos.purge.deleteSessions(keep: keep, keepRun: keepRun, before: before, after: after);
    if (!purged.isEmpty) {
      feed.changedAll();
    }
    return purged.sessions;
  }

  /// Closes the streams, then releases the statements of the DAOs and the
  /// lease of their tables.
  void close() {
    try {
      feed.close();
    } finally {
      daos.close();
    }
  }
}
