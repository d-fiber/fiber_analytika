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
import 'package:fiber_analytika/src/dao/purge_selection.dart';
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
/// final purged = daos.purge.sessions(
///   keep: current,
///   before: DateTime.utc(2026, 11),
/// ).delete();
/// purged.sessions; // how many sessions went
/// ```
final class PurgeDao extends AnalytikaDao {
  final ContextDao _contexts;
  final InsightDao _insights;

  /// The DAO of the deletions of [tables], which brings [_contexts] and
  /// [_insights] in line after them.
  PurgeDao(super.tables, {required this._contexts, required this._insights});

  /// The sessions started before [before], every session when it is
  /// `null`, other than [keep], the runs started before it other than
  /// [keepRun], and the days of use before the calendar day of [before] on
  /// the device.
  ///
  /// With [after], the sessions, runs and days dated after it are taken
  /// too, so that a row written while the clock of the device was ahead
  /// does not outlive the retention:
  ///
  /// ```dart
  /// final now = DateTime.now().toUtc();
  /// daos.purge
  ///     .sessions(
  ///       keep: null,
  ///       before: now.subtract(const Duration(days: 30)),
  ///       after: now.add(const Duration(days: 1)),
  ///     )
  ///     .delete();
  /// ```
  ///
  /// [after] is read only with [before]: without [before], every session
  /// is taken anyway.
  PurgeSelection sessions({required SessionId? keep, AnalytikaRunId? keepRun, DateTime? before, DateTime? after}) =>
      PurgeSelection(() => _delete(keep: keep, keepRun: keepRun, before: before, after: after));

  PurgeCount _delete({required SessionId? keep, required AnalytikaRunId? keepRun, DateTime? before, DateTime? after}) =>
      tables.transaction(() {
        final sessions = tables.sessions
            .where((s) {
              if (before != null) {
                s.any((o) {
                  o.startedAt.lt(before);
                  if (after != null) {
                    o.startedAt.gt(after);
                  }
                  return o;
                });
              }
              return s.not((o) => o.id.isIn([?keep]));
            })
            .delete()
            .orThrow();
        final runs = tables.runs
            .where((r) {
              if (before != null) {
                r.any((o) {
                  o.startedAt.lt(before);
                  if (after != null) {
                    o.startedAt.gt(after);
                  }
                  return o;
                });
              }
              return r.not((o) => o.id.isIn([?keepRun]));
            })
            .delete()
            .orThrow();
        if (before != null) {
          tables.days
              .where((d) {
                d.any((o) {
                  o.day.lt(_dayOf(before));
                  if (after != null) {
                    o.day.gt(_dayOf(after));
                  }
                  return o;
                });
                return d;
              })
              .delete()
              .orThrow();
        }
        if (sessions > 0) {
          _insights.rebuildHeatmaps();
        }
        if (sessions > 0 || runs > 0) {
          _contexts.unused.delete();
        }
        return PurgeCount(sessions: sessions, runs: runs);
      });

  /// The calendar day of [time] on the device, as the days of use are
  /// kept: `20261130`.
  static int _dayOf(DateTime time) {
    final local = time.toLocal();
    return local.year * 10000 + local.month * 100 + local.day;
  }
}
