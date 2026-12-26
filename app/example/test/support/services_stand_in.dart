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

final class ServicesStandIn {
  final AnalytikaDaos _daos;
  final AnalytikaFeed _feed;
  final MonotonicClock _time;
  final SessionId _session;

  ServicesStandIn._({required this._daos, required this._feed, required this._time, required this._session});

  static Future<ServicesStandIn> start() async {
    final daos = AnalytikaDaos();
    await daos.initialize(isInMemory: true);
    final feed = AnalytikaFeed();
    final time = MonotonicClock();
    AnalytikaLink.initialize(
      records: DaoScreenRecords(daos: daos, feed: feed, context: () => const AnalytikaContext()),
      time: time,
      isForeground: true,
    );
    final now = time.now();
    final session = daos.sessions.insert(
      number: 1,
      startedAt: now,
      entrySource: EntrySource.launcher,
      buildMode: AnalytikaBuildMode.current,
      context: daos.contexts.rowOf(const AnalytikaContext()),
    );
    AnalytikaLink.startSession(
      session: LiveSession(id: session, startedAt: now, isLaunch: true, isForeground: true),
      arrival: ScreenArrival.push,
      now: now,
    );
    AnalytikaLink.start();
    return ServicesStandIn._(daos: daos, feed: feed, time: time, session: session);
  }

  List<VisitRow> visits() {
    AnalytikaLink.flush();
    return _daos.visits.session(_session).get();
  }

  List<String> screens() => visits().map((visit) => visit.screen.value).toList();

  List<InteractionLine> interactions() => _daos.interactions.session(_session).lines();

  List<String> labelsOf(InteractionKind kind) => [
    for (final line in interactions())
      if (line.kind == kind) line.fullTarget.label,
  ];

  Future<void> stop() async {
    AnalytikaLink.stop();
    AnalytikaLink.endSession(exit: ScreenExit.sessionEnd, at: _time.now());
    AnalytikaLink.dispose();
    _feed.close();
    await _daos.dispose();
  }
}
