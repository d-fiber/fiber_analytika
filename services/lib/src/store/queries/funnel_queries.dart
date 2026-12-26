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
import 'package:fiber_services_analytika/src/model/funnel/funnel.dart';
import 'package:fiber_services_analytika/src/model/funnel/funnel_report.dart';
import 'package:meta/meta.dart';

/// The reads of the conversion of a [Funnel] over every session kept.
///
/// It reads, in at most three queries, every visit, event and tap that
/// matches one of the steps, groups them by session, sorts each session by
/// time, then walks each one through the steps in order.
@internal
final class FunnelQueries {
  final AnalytikaDaos _daos;

  /// The reads of the funnels of [daos].
  const FunnelQueries(AnalytikaDaos daos) : _daos = daos;

  /// The report of [funnel]: how many sessions reached each step, how many
  /// dropped before it, and the time from the step before.
  FunnelReport report(Funnel funnel) {
    final steps = funnel.steps;
    final reached = List<int>.filled(steps.length, 0);
    final times = [for (var i = 0; i < steps.length; i++) <Duration>[]];
    for (final session in _occurrencesOf(steps).values) {
      session.sort(_Occurrence.compare);
      _walk(funnel: funnel, session: session, reached: reached, times: times);
    }
    return FunnelReport(
      funnel: funnel,
      sessions: _daos.sessions.all.count(),
      steps: [
        for (var i = 0; i < steps.length; i++)
          FunnelStepReport(
            step: steps[i],
            reached: reached[i],
            dropOff: i == 0 ? 0 : reached[i - 1] - reached[i],
            conversion: reached[0] == 0 ? 0 : reached[i] / reached[0],
            averageTime: i == 0 ? null : _average(times[i]),
            medianTime: i == 0 ? null : _median(times[i]),
          ),
      ],
    );
  }

  /// The occurrences of [steps] in each session, by the id of the session.
  ///
  /// Each occurrence carries the index of its step, read once here, so
  /// that sorting a session never looks a step up again.
  Map<SessionId, List<_Occurrence>> _occurrencesOf(List<FunnelStep> steps) {
    final order = <FunnelStep, int>{};
    for (var i = 0; i < steps.length; i++) {
      order.putIfAbsent(steps[i], () => i);
    }
    final screens = <ScreenName, FunnelStep>{};
    final events = <AnalytikaEventName, FunnelStep>{};
    final taps = <String, FunnelStep>{};
    for (final step in order.keys) {
      switch (step) {
        case FunnelScreenStep(:final screen):
          screens[screen] = step;
        case FunnelEventStep(:final name):
          events[name] = step;
        case FunnelTapStep(:final target):
          taps[target.name] = step;
      }
    }
    final bySession = <SessionId, List<_Occurrence>>{};
    void addAll<K>({required List<Selected3<SessionId, DateTime, K>> rows, required Map<K, FunnelStep> steps}) {
      for (final Selected3(first: session, second: at, :third) in rows) {
        final step = steps[third];
        final position = order[step];
        if (step != null && position != null) {
          bySession.putIfAbsent(session, () => []).add(_Occurrence(step: step, order: position, at: at));
        }
      }
    }

    if (screens.isNotEmpty) {
      addAll(rows: _daos.visits.openings(screens.keys), steps: screens);
    }
    if (events.isNotEmpty) {
      addAll(rows: _daos.events.occurrences(events.keys), steps: events);
    }
    if (taps.isNotEmpty) {
      addAll(rows: _daos.interactions.tapsOn(taps.keys), steps: taps);
    }
    return bySession;
  }

  /// Walks the [session] occurrences, sorted by time, through the steps of
  /// [funnel], counting each step its furthest attempt reached in
  /// [reached] and the time from the step before in [times].
  static void _walk({
    required Funnel funnel,
    required List<_Occurrence> session,
    required List<int> reached,
    required List<List<Duration>> times,
  }) {
    final attempt = _furthestAttempt(funnel: funnel, session: session);
    for (var step = 0; step < attempt.length; step++) {
      reached[step]++;
      if (step > 0) {
        times[step].add(attempt[step].difference(attempt[step - 1]));
      }
    }
  }

  /// The times of the steps reached by the furthest attempt of [session]
  /// through [funnel], the earliest of the furthest ones.
  ///
  /// An attempt starts at an occurrence of the first step. When the next
  /// step comes more than `within` after that start, the next attempt
  /// starts at the latest occurrence of the first step before it, as a
  /// user who starts a checkout again.
  static List<DateTime> _furthestAttempt({required Funnel funnel, required List<_Occurrence> session}) {
    final steps = funnel.steps;
    final within = funnel.within;
    var furthest = const <DateTime>[];
    var start = 0;
    while (start < session.length) {
      final attempt = <DateTime>[];
      var restart = -1;
      var isLate = false;
      for (var index = start; index < session.length && attempt.length < steps.length; index++) {
        final occurrence = session[index];
        if (attempt.isNotEmpty && occurrence.step == steps.first) {
          restart = index;
        }
        if (occurrence.step != steps[attempt.length]) continue;
        if (attempt.isNotEmpty && within != null && occurrence.at.difference(attempt.first) > within) {
          isLate = true;
          break;
        }
        attempt.add(occurrence.at);
      }
      if (attempt.length > furthest.length) {
        furthest = attempt;
      }
      if (!isLate || restart < 0) break;
      start = restart;
    }
    return furthest;
  }

  static Duration? _average(List<Duration> times) {
    if (times.isEmpty) return null;
    var total = 0;
    for (final time in times) {
      total += time.inMicroseconds;
    }
    return Duration(microseconds: total ~/ times.length);
  }

  static Duration? _median(List<Duration> times) {
    if (times.isEmpty) return null;
    final sorted = [...times]..sort();
    final middle = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[middle];
    return Duration(microseconds: (sorted[middle - 1].inMicroseconds + sorted[middle].inMicroseconds) ~/ 2);
  }
}

/// A step of a funnel reached in a session at [at].
final class _Occurrence {
  final FunnelStep step;

  /// The index of the first appearance of [step] in the funnel.
  final int order;
  final DateTime at;

  const _Occurrence({required this.step, required this.order, required this.at});

  /// Orders two occurrences by time, then by the order of their steps in
  /// the funnel when they happened at the same time.
  static int compare(_Occurrence a, _Occurrence b) {
    final byTime = a.at.compareTo(b.at);
    return byTime != 0 ? byTime : a.order.compareTo(b.order);
  }
}
