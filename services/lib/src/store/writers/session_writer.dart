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
import 'package:meta/meta.dart';

/// The writes of the sessions through their DAO: their rows, their end and
/// active time kept up to date, and what is learned of them once they
/// started, each telling the streams of the sessions.
@internal
final class SessionWriter {
  final SessionDao _dao;
  final PurgeDao _purge;
  final AnalytikaFeed _feed;

  /// The writes of the sessions of [daos], telling [_feed].
  SessionWriter({required AnalytikaDaos daos, required this._feed}) : _dao = daos.sessions, _purge = daos.purge;

  /// The sessions started before [before], every session when it is
  /// `null`, other than [keep], and the runs started before it other than
  /// [keepRun], as `PurgeDao.sessions` selects them; [after] takes the rows
  /// dated after it too.
  ///
  /// Its `delete()` deletes them with their visits, interactions, events
  /// and changes, and the contexts no row uses any more, then tells every
  /// stream to read again when something went:
  ///
  /// ```dart
  /// store.sessions.except(keep: current, before: cutoff).delete().sessions;
  /// ```
  PurgeSelection except({required SessionId? keep, AnalytikaRunId? keepRun, DateTime? before, DateTime? after}) =>
      PurgeSelection(() {
        final purged = _purge.sessions(keep: keep, keepRun: keepRun, before: before, after: after).delete();
        if (!purged.isEmpty) {
          _feed.deleted();
        }
        return purged;
      });

  /// The end of the latest session, `null` when there is none.
  DateTime? lastEnd() => _dao.lastEnd();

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
  }) {
    final id = _dao.insert(
      number: number,
      startedAt: startedAt,
      entrySource: entrySource,
      buildMode: buildMode,
      context: context,
      sincePrevious: sincePrevious,
      appVersion: appVersion,
      runId: runId,
    );
    _feed.changed(AnalytikaTable.sessions);
    return id;
  }

  /// Writes the last time the session [id] was in use and its active
  /// time, as it ends or as a visit of it ends.
  void update({required SessionId id, required DateTime endedAt, required Duration activeTime}) {
    _dao.touch(id: id, endedAt: endedAt, activeTime: activeTime);
    _feed.changed(AnalytikaTable.sessions);
  }

  /// Writes the last time the session [id] was in use and its active time
  /// before a read, telling no stream.
  void touch({required SessionId id, required DateTime endedAt, required Duration activeTime}) =>
      _dao.touch(id: id, endedAt: endedAt, activeTime: activeTime);

  /// Sets how the user came into the session [id].
  void setEntrySource({required SessionId id, required EntrySource source}) {
    _dao.setEntrySource(id: id, source: source);
    _feed.changed(AnalytikaTable.sessions);
  }

  /// Sets the time from the launch to the first frame of the session [id].
  void setColdStart({required SessionId id, required Duration coldStart}) {
    _dao.setColdStart(id: id, coldStart: coldStart);
    _feed.changed(AnalytikaTable.sessions);
  }

  /// Sets the version of the app of the session [id].
  void setAppVersion({required SessionId id, required String version}) {
    _dao.setAppVersion(id: id, version: version);
    _feed.changed(AnalytikaTable.sessions);
  }
}
