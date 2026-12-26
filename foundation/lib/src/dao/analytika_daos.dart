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
import 'package:fiber_analytika/src/dao/context_dao.dart';
import 'package:fiber_analytika/src/dao/event_dao.dart';
import 'package:fiber_analytika/src/dao/insight_dao.dart';
import 'package:fiber_analytika/src/dao/interaction_dao.dart';
import 'package:fiber_analytika/src/dao/purge_dao.dart';
import 'package:fiber_analytika/src/dao/run_dao.dart';
import 'package:fiber_analytika/src/dao/session_dao.dart';
import 'package:fiber_analytika/src/dao/setting_dao.dart';
import 'package:fiber_analytika/src/dao/visit_dao.dart';
import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_observable/fiber_observable.dart';
import 'package:sqlite3/common.dart';

/// Every DAO of the analytics, over one lease of their tables.
///
/// The analytics build it, await [initialize] once when they start, read
/// and write through its DAOs while they run, and [dispose] it when they
/// stop. Each DAO prepares its hand-written statements at their first use,
/// so the setup costs only the lease and the migrations the module is
/// missing.
///
/// ```dart
/// final daos = AnalytikaDaos();
/// await daos.initialize();
/// daos.transaction(() {
///   daos.settings.key(AnalytikaSetting.sessionCount).save('1');
/// });
/// await daos.dispose();
/// ```
final class AnalytikaDaos with Initializable {
  final AnalytikaTables _tables;

  /// The settings and the days of use.
  late final SettingDao settings = SettingDao(_tables);

  /// The setups of the device.
  late final ContextDao contexts = ContextDao(_tables);

  /// The sessions.
  late final SessionDao sessions = SessionDao(_tables);

  /// The visits of screens, their scrolls and their sections.
  late final VisitDao visits = VisitDao(_tables);

  /// The interactions.
  late final InteractionDao interactions = InteractionDao(_tables);

  /// The custom events.
  late final EventDao events = EventDao(_tables);

  /// The heatmaps, the adoption, the replays and the totals of the screens.
  late final InsightDao insights = InsightDao(_tables);

  /// The runs and their changes.
  late final RunDao runs = RunDao(_tables);

  /// The purge of the retention and the clearing of the sessions.
  late final PurgeDao purge = PurgeDao(_tables, contexts: contexts, insights: insights);

  /// The DAOs of [tables], or of tables of their own when it is `null`;
  /// nothing is read until [initialize].
  ///
  /// A test passes the [tables] it also writes to directly:
  ///
  /// ```dart
  /// final tables = AnalytikaTables();
  /// await tables.initialize(isInMemory: true);
  /// final daos = AnalytikaDaos(tables: tables);
  /// await daos.initialize();
  /// ```
  AnalytikaDaos({AnalytikaTables? tables}) : _tables = tables ?? AnalytikaTables();

  /// Sets up the tables of the analytics, bringing them up to date first.
  ///
  /// [isInMemory] sets them up on an empty database in memory, and
  /// [database] and [keys] replace the file and the system key store, in a
  /// test. Throws what the tables throw when the file cannot be read. A
  /// second call returns at once, and its arguments are ignored, as they
  /// are when the tables were set up before.
  Future<void> initialize({
    bool isInMemory = false,
    CommonDatabase? database,
    DatabaseKeyStore keys = const DatabaseKeyStore.secure(),
  }) => initializing(() => _tables.initialize(isInMemory: isInMemory, database: database, keys: keys));

  /// Runs [write] in one transaction, so that the rows it writes are one
  /// commit, and returns what it returns.
  ///
  /// A transaction a DAO starts inside it is a savepoint of this one.
  T transaction<T>(T Function() write) {
    checkInitialized();
    return _tables.transaction(write);
  }

  /// Releases the statements of every DAO, then the lease of the tables,
  /// which closes the file when no other module holds it.
  ///
  /// [initialize] may set them up again afterwards.
  Future<void> dispose() => disposing(() async {
    try {
      for (final dao in <AnalytikaDao>[
        settings,
        contexts,
        sessions,
        visits,
        interactions,
        events,
        insights,
        runs,
        purge,
      ]) {
        dao.dispose();
      }
    } finally {
      await _tables.dispose();
    }
  });
}
