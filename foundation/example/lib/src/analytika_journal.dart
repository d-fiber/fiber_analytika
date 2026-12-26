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
import 'package:fiber_analytika_example/src/session_summary.dart';

final class AnalytikaJournal {
  final AnalytikaDaos _daos;

  const AnalytikaJournal(this._daos);

  List<SessionSummary> latest(int count) => _daos.sessions
      .latestFirst(limit: count)
      .map(
        (session) => SessionSummary(
          id: session.id,
          number: session.number,
          startedAt: session.startedAt,
          path: _daos.visits.session(session.id).get().map((visit) => visit.screen).toList(),
          taps: [
            for (final line in _daos.interactions.session(session.id).lines())
              if (line.kind == InteractionKind.tap) line.fullTarget.label,
          ],
          events: _daos.events.where(EventFilter(session: session.id)).get().map((line) => line.name).toList(),
        ),
      )
      .toList();

  int countOf(AnalytikaEventName name) => _daos.events.where(EventFilter(names: [name])).count();

  int tapsOn(ScreenName screen) => _daos.insights.heatmapCells(screen).fold(0, (taps, cell) => taps + cell.taps);

  int forgetBefore(DateTime cutoff) => _daos.purge.sessions(keep: null, before: cutoff).delete().sessions;
}
