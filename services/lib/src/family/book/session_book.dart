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
import 'package:fiber_services_analytika/src/analytika_state.dart';
import 'package:fiber_services_analytika/src/family/write_analytika.dart';
import 'package:fiber_services_analytika/src/model/analytika_session.dart';
import 'package:fiber_services_analytika/src/model/replay/replay_event.dart';
import 'package:fiber_services_analytika/src/read/analytika_observable.dart';
import 'package:fiber_services_analytika/src/read/read_equality.dart';
import 'package:fiber_services_analytika/src/read/session_query.dart';
import 'package:flutter/foundation.dart';

/// The sessions, reached through `Analytika.sessions`: the current one,
/// those kept, how the user came in, and their deletion.
///
/// ```dart
/// final latest = Analytika.sessions.latest(5).value;
/// Analytika.sessions.count.stream.listen((count) => print(count));
/// Analytika.sessions.setEntrySource(EntrySource.notification);
/// Analytika.sessions.clearBefore(DateTime.now().subtract(Duration(days: 7)));
/// ```
///
/// The reads give the latest session first. Their `value` throws an
/// `AnalytikaException` before `Analytika.initialize()`, and their `stream`
/// gives it as an error.
final class SessionBook {
  static const List<AnalytikaTable> _tables = [AnalytikaTable.sessions];
  static final ObservableEquality<List<AnalytikaSession>> _sameSessions = ReadEqualities.listsBy(
    (session) => session.toJson(),
  );
  static final ObservableEquality<AnalytikaSession?> _sameSession = ReadEqualities.nullableBy(
    (session) => session.toJson(),
  );

  /// The sessions of `Analytika.sessions`, which is how an app reaches
  /// them.
  @internal
  const SessionBook.internal();

  /// The id of the session being recorded, `null` before
  /// `Analytika.initialize()`.
  SessionId? get currentId => AnalytikaState.recorder?.sessionId;

  /// The session being recorded, `null` before `Analytika.initialize()`.
  AnalytikaObservable<AnalytikaSession?> get current => AnalytikaObservable.query(
    read: (queries) {
      final id = AnalytikaState.recorder?.sessionId;
      return id == null ? null : queries.sessions.byId(id);
    },
    same: _sameSession,
    tables: _tables,
  );

  /// Every session kept.
  AnalytikaObservable<List<AnalytikaSession>> get all => where(const SessionQuery());

  /// The [count] sessions started last, all of them when fewer are kept.
  ///
  /// Its reads throw an `AnalytikaException` of code `invalidQuery` when
  /// [count] is negative.
  AnalytikaObservable<List<AnalytikaSession>> latest(int count) => where(SessionQuery(limit: count));

  /// The sessions started from [start], included, to [end], excluded.
  ///
  /// Its reads throw an `AnalytikaException` of code `invalidQuery` when
  /// [end] is before [start].
  AnalytikaObservable<List<AnalytikaSession>> between({required DateTime start, required DateTime end}) =>
      where(SessionQuery(from: start, to: end));

  /// The sessions [query] takes.
  ///
  /// Its reads throw an `AnalytikaException` of code `invalidQuery` for a
  /// negative limit, or an end before its start.
  AnalytikaObservable<List<AnalytikaSession>> where(SessionQuery query) => AnalytikaObservable.query(
    check: query.check,
    read: (queries) => queries.sessions.where(query),
    same: _sameSessions,
    tables: _tables,
  );

  /// The session [id], `null` when no session has it, as after it was
  /// deleted.
  AnalytikaObservable<AnalytikaSession?> byId(SessionId id) =>
      AnalytikaObservable.query(read: (queries) => queries.sessions.byId(id), same: _sameSession, tables: _tables);

  /// How many sessions are kept.
  AnalytikaObservable<int> get count => AnalytikaObservable.query(
    read: (queries) => queries.sessions.count(),
    same: ReadEqualities.values(),
    tables: _tables,
  );

  /// The structural replay of the session [id]: its screens entered and
  /// left, its taps with their position from 0 to 1 on the screen and
  /// their target, its scroll steps, its sections seen, its fields focused
  /// by name, its errors by count and its trips to the background, in the
  /// order they happened. Empty when no session has this id.
  ///
  /// It holds no screenshot, no video and no text. It gives at most
  /// `ReplayEvent.limit` events, the earliest ones, then a
  /// `ReplayTruncated` that tells how many were left out.
  ///
  /// ```dart
  /// for (final event in Analytika.sessions.replay(sessionId).value) {
  ///   print(event.toJson());
  /// }
  /// ```
  ///
  /// A long session read live is costly to follow: prefer reading its
  /// `value` when the screen needs it over listening to its `stream`.
  AnalytikaObservable<List<ReplayEvent>> replay(SessionId id) => AnalytikaObservable.query(
    read: (queries) => queries.replays.replay(id),
    same: listEquals,
    tables: const [AnalytikaTable.sessions, AnalytikaTable.visits, AnalytikaTable.interactions, AnalytikaTable.runs],
  );

  /// Sets how the user came into the current session: an app calls it
  /// once it knows whether a deep link or a notification opened it. Does
  /// nothing while no session is recorded.
  void setEntrySource(EntrySource source) => AnalytikaState.recorder?.setEntrySource(source);

  /// Deletes every session but the current one, with their screens,
  /// interactions, events and uses of the features, and every run but the
  /// current one with its changes, and returns how many sessions it
  /// deleted.
  ///
  /// The count of sessions, the first launch, the retention and the days of
  /// use are kept. The
  /// current session stays, so what is recorded next goes on in it.
  ///
  /// Throws an `AnalytikaException` before `Analytika.initialize()`, and
  /// of code `unavailable` when the sessions cannot be deleted.
  int clear() => writeAnalytika(
    write: (recorder) => recorder.store.deleteSessions(keep: recorder.sessionId, keepRun: recorder.runs.runId),
    action: 'be cleared',
  );

  /// Deletes the sessions started before [cutoff], other than the current
  /// one, with their screens, interactions, events and uses of the
  /// features, the runs started before it but the current one, and the
  /// days of use before its day, and returns how many sessions it deleted.
  /// A session started exactly at [cutoff] is kept.
  ///
  /// Throws what [clear] throws.
  int clearBefore(DateTime cutoff) => writeAnalytika(
    write: (recorder) =>
        recorder.store.deleteSessions(keep: recorder.sessionId, keepRun: recorder.runs.runId, before: cutoff),
    action: 'be cleared',
  );
}
