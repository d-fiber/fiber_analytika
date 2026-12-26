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
import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_services_analytika/src/model/journey/journey.dart';
import 'package:fiber_services_analytika/src/model/journey/journey_query.dart';
import 'package:fiber_services_analytika/src/model/journey/screen_transition.dart';
import 'package:meta/meta.dart';

/// The reads of the paths of the sessions: the journeys, and the screens
/// visited right after or right before a screen.
///
/// The path of a session is the order of its visits, a screen visited
/// twice in a row counted once.
@internal
final class JourneyQueries {
  final AnalytikaDaos _daos;

  /// A character no screen name holds, between the names of a key.
  static const String _separator = '\u001f';

  /// The reads of the paths of [daos].
  const JourneyQueries(AnalytikaDaos daos) : _daos = daos;

  /// The journeys [query] takes, the one gone through by the most sessions
  /// first.
  List<Journey> journeys(JourneyQuery query) {
    final counts = <String, _JourneyCount>{};
    final path = <ScreenName>[];
    var sessions = 0;
    SessionId? session;
    void countPath() {
      final pathSession = session;
      if (pathSession == null || path.isEmpty) return;
      sessions++;
      _countWindows(path: path, query: query, session: pathSession, counts: counts);
      path.clear();
    }

    for (final Selected2(first: rowSession, second: screen) in _daos.visits.paths()) {
      if (rowSession != session) {
        countPath();
        session = rowSession;
      }
      if (path.isEmpty || path.last != screen) {
        path.add(screen);
      }
    }
    countPath();
    final ranked = counts.values.toList()..sort(_JourneyCount.compare);
    return ranked
        .take(query.limit)
        .map(
          (count) => Journey(
            steps: List.unmodifiable(count.steps),
            sessions: count.sessions,
            occurrences: count.occurrences,
            share: count.sessions / sessions,
          ),
        )
        .toList();
  }

  /// The screens visited right after [screen], the most frequent first.
  List<ScreenTransition> nextScreens(ScreenName screen) => _transitions(screen: screen, offset: 1);

  /// The screens visited right before [screen], the most frequent first.
  List<ScreenTransition> previousScreens(ScreenName screen) => _transitions(screen: screen, offset: -1);

  /// The screens visited [offset] visits away from [screen] in the same
  /// session, the screen itself left out.
  List<ScreenTransition> _transitions({required ScreenName screen, required int offset}) {
    final counts = _daos.insights.transitions(screen: screen, offset: offset);
    final total = counts.fold(0, (sum, count) => sum + count.count);
    return counts
        .map((count) => ScreenTransition(screen: count.screen, count: count.count, share: count.count / total))
        .toList();
  }

  /// Counts in [counts] each window of [path], the path of [session], that
  /// [query] takes.
  static void _countWindows({
    required List<ScreenName> path,
    required JourneyQuery query,
    required SessionId session,
    required Map<String, _JourneyCount> counts,
  }) {
    final length = query.length;
    final from = query.from;
    for (var start = 0; start + length <= path.length; start++) {
      if (from != null && path[start] != from) continue;
      final steps = path.sublist(start, start + length);
      final key = steps.join(_separator);
      (counts[key] ??= _JourneyCount(key: key, steps: steps)).count(session);
    }
  }
}

/// The count of one journey while the paths are read.
final class _JourneyCount {
  final String key;
  final List<ScreenName> steps;
  int sessions = 0;
  int occurrences = 0;
  SessionId? _lastSession;

  _JourneyCount({required this.key, required this.steps});

  void count(SessionId session) {
    occurrences++;
    if (session != _lastSession) {
      _lastSession = session;
      sessions++;
    }
  }

  /// The most sessions first, then the most occurrences, then by name.
  static int compare(_JourneyCount a, _JourneyCount b) {
    final bySessions = b.sessions.compareTo(a.sessions);
    if (bySessions != 0) return bySessions;
    final byOccurrences = b.occurrences.compareTo(a.occurrences);
    return byOccurrences != 0 ? byOccurrences : a.key.compareTo(b.key);
  }
}
