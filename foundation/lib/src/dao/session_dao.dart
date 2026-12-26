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
import 'package:fiber_analytika/src/dao/limited_query.dart';
import 'package:fiber_analytika/src/model/analytika_build_mode.dart';
import 'package:fiber_analytika/src/model/entry_source.dart';
import 'package:fiber_analytika/src/model/run/analytika_run_id.dart';
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/tables/context_row.dart';
import 'package:fiber_analytika/src/tables/session_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// The reads and writes of `analytika_sessions`: the rows of the sessions,
/// their end and active time kept up to date, and what is learned of them
/// once they started.
///
/// ```dart
/// final id = daos.sessions.insert(
///   number: 1,
///   startedAt: DateTime.utc(2026, 11, 30),
///   entrySource: EntrySource.launcher,
///   buildMode: AnalytikaBuildMode.release,
///   context: daos.contexts.rowOf(const AnalytikaContext()),
/// );
/// daos.sessions.key(id).get()?.number; // 1
/// ```
final class SessionDao extends AnalytikaDao {
  /// The DAO of the sessions of [tables].
  SessionDao(super.tables);

  /// The end of the latest session, its start when it never ended, `null`
  /// when there is none.
  DateTime? lastEnd() {
    final last = tables.sessions.order(column: (s) => s.id, isDescending: true).first();
    return last == null ? null : last.endedAt ?? last.startedAt;
  }

  /// Adds a session, and returns its id.
  SessionId insert({
    required int number,
    required DateTime startedAt,
    required EntrySource entrySource,
    required AnalytikaBuildMode buildMode,
    required ContextRow context,
    Duration? sincePrevious,
    String? appVersion,
    AnalytikaRunId? runId,
  }) => tables.sessions
      .insert(
        SessionRowDraft(
          number: number,
          startedAt: startedAt,
          entrySource: entrySource,
          buildMode: buildMode,
          sincePrevious: sincePrevious,
          appVersion: appVersion,
          context: context,
          runId: runId,
        ),
      )
      .orThrow()
      .id;

  /// Writes the last time the session [id] was in use and its active time.
  void touch({required SessionId id, required DateTime endedAt, required Duration activeTime}) => tables.sessions
      .key(id)
      .update(
        (o) => o
          ..endedAt(endedAt)
          ..activeTime(activeTime),
      )
      .orThrow();

  /// Sets how the user came into the session [id].
  void setEntrySource({required SessionId id, required EntrySource source}) =>
      tables.sessions.key(id).update((o) => o.entrySource(source)).orThrow();

  /// Sets the time from the launch to the first frame of the session [id].
  void setColdStart({required SessionId id, required Duration coldStart}) =>
      tables.sessions.key(id).update((o) => o.coldStart(coldStart)).orThrow();

  /// Sets the version of the app of the session [id].
  void setAppVersion({required SessionId id, required String version}) =>
      tables.sessions.key(id).update((o) => o.appVersion(version)).orThrow();

  /// The sessions started from [from] and before [to], each bound left out
  /// when `null`, the latest first, [limit] at most, every one when it is
  /// `null`.
  ///
  /// Each row carries the setup of the device it started in, read by the
  /// join of its related row.
  List<SessionRow> latestFirst({DateTime? from, DateTime? to, int? limit}) {
    final sessions = tables.sessions;
    if (from == null && to == null) return sessions.order(column: (s) => s.id, isDescending: true).getUpTo(limit);
    return sessions
        .where((s) {
          if (from != null) {
            s.startedAt.gte(from);
          }
          if (to != null) {
            s.startedAt.lt(to);
          }
          return s;
        })
        .order(column: (s) => s.id, isDescending: true)
        .getUpTo(limit);
  }

  /// The session [id], whose `get()` is `null` when no session has it.
  ///
  /// ```dart
  /// daos.sessions.key(id).get()?.number;
  /// ```
  KeySelection<SessionRow> key(SessionId id) => KeySelection.of(tables.sessions.key(id));

  /// Every session kept, in the order they started.
  ///
  /// ```dart
  /// daos.sessions.all.count();
  /// ```
  ListSelection<SessionRow> get all => ListSelection.of(tables.sessions.order(column: (s) => s.id));

  /// Whether the first session of the app is still kept, so that every
  /// row written since the first launch is too.
  bool isFirstKept() => tables.sessions.where((s) => s.number.eq(1)).exists();

  /// The start of every session kept, in no order.
  List<DateTime> startTimes() => tables.sessions.select((s) => s.startedAt).get();

  /// The version of the app of the latest session that knows it, `null`
  /// when none does.
  String? latestAppVersion() => tables.sessions
      .where((s) => s.appVersion.isNotNull())
      .order(column: (s) => s.id, isDescending: true)
      .select((s) => s.appVersion)
      .first();

  /// The average active time of the sessions kept, `null` when there is
  /// none.
  Duration? averageActiveTime() => tables.usageSql.averageSessionTime().single;
}
