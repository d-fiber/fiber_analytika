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

import 'package:fiber_analytika/src/dao/analytika_dao.dart';
import 'package:fiber_analytika/src/dao/context_dao.dart';
import 'package:fiber_analytika/src/dao/insight_dao.dart';
import 'package:fiber_analytika/src/dao/purge_count.dart';
import 'package:fiber_analytika/src/model/run/analytika_run_id.dart';
import 'package:fiber_analytika/src/model/session_id.dart';

/// The deletions that cross the tables of the analytics: the purge of the
/// retention, and the clearing of the sessions.
///
/// The visits, interactions, events, replays and uses of the features of a
/// session go with it, as their rows refer to it, and the changes of a run
/// with the run. The days of use before the cutoff go with them. What the
/// other tables add up, the heatmaps and the setups of the device, is
/// brought in line in the same transaction. Only the settings, such as the
/// first launch and the count of sessions, outlive the retention.
///
/// ```dart
/// final purged = daos.purge.deleteSessions(
///   keep: current,
///   before: DateTime.utc(2026, 11),
/// );
/// purged.sessions; // how many sessions went
/// ```
final class PurgeDao extends AnalytikaDao {
  final ContextDao _contexts;
  final InsightDao _insights;

  /// The DAO of the deletions of [tables], which brings [_contexts] and
  /// [_insights] in line after them.
  PurgeDao(super.tables, {required this._contexts, required this._insights});

  /// Deletes the sessions started before [before], every session when it
  /// is `null`, other than [keep], the runs started before it other than
  /// [keepRun], and the days of use before the calendar day of [before] on
  /// the device, in one transaction, and returns how many sessions and
  /// runs it deleted.
  ///
  /// The heatmaps are counted anew when a session went, and the setups no
  /// row uses any more are deleted when a session or a run went.
  PurgeCount deleteSessions({required SessionId? keep, AnalytikaRunId? keepRun, DateTime? before}) =>
      tables.transaction(() {
        final sessions = tables.sessions
            .where((s) {
              if (before != null) {
                s.startedAt.lt(before);
              }
              return s.not((o) => o.id.isIn([?keep]));
            })
            .delete()
            .orThrow();
        final runs = tables.runs
            .where((r) {
              if (before != null) {
                r.startedAt.lt(before);
              }
              return r.not((o) => o.id.isIn([?keepRun]));
            })
            .delete()
            .orThrow();
        if (before != null) {
          final local = before.toLocal();
          final day = local.year * 10000 + local.month * 100 + local.day;
          tables.days.where((d) => d.day.lt(day)).delete().orThrow();
        }
        if (sessions > 0) {
          _insights.rebuildHeatmaps();
        }
        if (sessions > 0 || runs > 0) {
          _contexts.deleteUnused();
        }
        return PurgeCount(sessions: sessions, runs: runs);
      });
}
