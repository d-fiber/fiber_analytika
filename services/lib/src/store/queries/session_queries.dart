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
import 'package:fiber_services_analytika/src/model/analytika_session.dart';
import 'package:fiber_services_analytika/src/read/session_query.dart';
import 'package:fiber_services_analytika/src/store/settings/analytika_settings.dart';
import 'package:meta/meta.dart';

/// The reads of the sessions, each with the setup of the device it
/// started in, read by the join of its related row.
@internal
final class SessionQueries {
  final AnalytikaDaos _daos;
  final SessionDao _dao;

  /// The reads of the sessions of [daos].
  SessionQueries(AnalytikaDaos daos) : _daos = daos, _dao = daos.sessions;

  /// The sessions [query] takes, the latest first.
  List<AnalytikaSession> where(SessionQuery query) => [
    for (final row in _dao.latestFirst(from: query.from, to: query.to, limit: query.limit)) _sessionOf(row),
  ];

  /// The session [id], `null` when no session has it.
  AnalytikaSession? byId(SessionId id) => switch (_dao.find(id)) {
    final row? => _sessionOf(row),
    null => null,
  };

  /// The runs of the sessions [ids], those without a run left out.
  Set<AnalytikaRunId> runsOf(Iterable<SessionId> ids) => {
    for (final id in ids)
      if (_dao.find(id)?.runId case final run?) run,
  };

  /// How many sessions are kept.
  int count() => _dao.count();

  /// How many sessions started since the first launch, kept when the
  /// retention deletes the old sessions.
  int started() => AnalytikaSettings.read(_daos).sessionCount;

  static AnalytikaSession _sessionOf(SessionRow row) => AnalytikaSession(
    id: row.id,
    number: row.number,
    startedAt: row.startedAt,
    endedAt: row.endedAt,
    activeTime: row.activeTime,
    entrySource: row.entrySource,
    coldStart: row.coldStart,
    sincePrevious: row.sincePrevious,
    appVersion: row.appVersion,
    buildMode: row.buildMode,
    context: row.context?.context,
    runId: row.runId,
  );
}
