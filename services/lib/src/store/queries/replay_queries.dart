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
import 'package:fiber_services_analytika/src/model/breadcrumb/analytika_breadcrumbs.dart';
import 'package:fiber_services_analytika/src/model/breadcrumb/screen_breadcrumb.dart';
import 'package:fiber_services_analytika/src/model/breadcrumb/tap_breadcrumb.dart';
import 'package:fiber_services_analytika/src/model/replay/replay_event.dart';
import 'package:fiber_services_analytika/src/model/run/run_change.dart';
import 'package:meta/meta.dart';

/// The reads of what the user did, step by step: the replay of a session
/// and the breadcrumbs of the last moments.
///
/// A replay merges the visits, the interactions, the steps kept for the
/// replay and the trips of the run to the background.
@internal
final class ReplayQueries {
  final AnalytikaDaos _daos;

  /// The stored kind of a [LifecycleChanged], the only changes a replay
  /// shows.
  static const String _lifecycleKind = 'lifecycle';
  static final List<InteractionKind> _replayedKinds = [
    for (final kind in InteractionKind.values)
      if (kind.tapKind != null) kind,
    InteractionKind.rageTap,
    InteractionKind.fieldFocus,
    InteractionKind.errorShown,
  ];

  /// The reads of the replays of [daos].
  const ReplayQueries(AnalytikaDaos daos) : _daos = daos;

  /// The replay of the session [id], in the order its steps happened, at
  /// most [ReplayEvent.limit] of them followed by a [ReplayTruncated];
  /// empty when no session has this id.
  List<ReplayEvent> replay(SessionId id) {
    final session = _daos.sessions.key(id).get();
    if (session == null) return const [];
    final steps = <_Step>[
      ..._visitSteps(id),
      ..._interactionSteps(id),
      ..._replaySteps(id),
      if (session.runId case final run?) ..._lifecycleSteps(run: run, from: session.startedAt, to: session.endedAt),
    ];
    for (var i = 0; i < steps.length; i++) {
      steps[i].order = i;
    }
    steps.sort(_Step.compare);
    if (steps.length <= ReplayEvent.limit) return List.unmodifiable(steps.map((step) => step.event));
    final kept = steps.take(ReplayEvent.limit).map((step) => step.event);
    return List.unmodifiable([...kept, ReplayTruncated(at: kept.last.at, dropped: steps.length - ReplayEvent.limit)]);
  }

  /// The [count] last screens and taps, the oldest first.
  AnalytikaBreadcrumbs breadcrumbs(int count) => AnalytikaBreadcrumbs(
    screens: _daos.visits
        .latest(count)
        .reversed
        .map(
          (row) => ScreenBreadcrumb(screen: row.screen, openedAt: row.openedAt, closedAt: row.closedAt, exit: row.exit),
        )
        .toList(),
    taps: [
      for (final line in _daos.interactions.latestTaps(count).reversed)
        if (line.kind.tapKind case final kind?)
          TapBreadcrumb(at: line.at, kind: kind, target: line.fullTarget, screen: line.screen),
    ],
  );

  Iterable<_Step> _visitSteps(SessionId id) sync* {
    for (final row in _daos.visits.session(id).get()) {
      yield _Step(
        event: ReplayScreenEntered(at: row.openedAt, screen: row.screen, arrival: row.arrival),
        rank: _Step.enterRank,
      );
      final closedAt = row.closedAt;
      final exit = row.exit;
      if (closedAt != null && exit != null) {
        yield _Step(
          event: ReplayScreenLeft(at: closedAt, screen: row.screen, exit: exit),
          rank: _Step.leaveRank,
        );
      }
    }
  }

  Iterable<_Step> _interactionSteps(SessionId id) sync* {
    for (final row in _daos.interactions.kinds(session: id, kinds: _replayedKinds).get()) {
      final at = row.at;
      final x = row.x ?? 0;
      final y = row.y ?? 0;
      final amount = row.amount ?? 0;
      final event = switch (row.kind) {
        InteractionKind.rageTap => ReplayRageTap(at: at, taps: amount, x: x, y: y, target: _targetOf(row)),
        InteractionKind.fieldFocus => ReplayFieldFocus(
          at: at.subtract(Duration(milliseconds: amount)),
          field: _targetOf(row),
          duration: Duration(milliseconds: amount),
        ),
        InteractionKind.errorShown => ReplayErrorsShown(at: at, count: 1),
        final kind => switch (kind.tapKind) {
          final tap? => ReplayTap(at: at, kind: tap, x: x, y: y, target: _targetOf(row)),
          null => null,
        },
      };
      if (event != null) {
        yield _Step(event: event, rank: _Step.actionRank);
      }
    }
  }

  Iterable<_Step> _replaySteps(SessionId id) sync* {
    for (final row in _daos.insights.replay(id).get()) {
      final name = row.name ?? '';
      final amount = row.amount ?? 0;
      yield _Step(
        event: switch (row.kind) {
          ReplayKind.scroll => ReplayScroll(at: row.at, scrollable: ScrollableName(name), depth: amount),
          ReplayKind.sectionSeen => ReplaySectionSeen(at: row.at, section: SectionName(name)),
          ReplayKind.fieldErrors => ReplayErrorsShown(at: row.at, count: amount),
        },
        rank: _Step.screenRank,
      );
    }
  }

  Iterable<_Step> _lifecycleSteps({required AnalytikaRunId run, required DateTime from, required DateTime? to}) sync* {
    for (final row in _daos.runs.key(run).changes(kind: _lifecycleKind, from: from, to: to)) {
      if (RunChange.fromStored(kind: row.kind, value: row.value, at: row.at) case LifecycleChanged(
        :final isForeground,
      )) {
        yield _Step(
          event: ReplayLifecycle(at: row.at, isForeground: isForeground),
          rank: _Step.lifecycleRank,
        );
      }
    }
  }

  static AnalytikaTarget _targetOf(InteractionRow row) =>
      AnalytikaTarget(label: row.target ?? '', source: row.targetSource ?? TargetSource.type);
}

/// An event of a replay with what orders it among the events of the same
/// time.
final class _Step {
  /// A tap or an interaction, made on the screen before it changes.
  static const int actionRank = 0;

  /// The end of a visit, before the start of the next one.
  static const int leaveRank = 1;

  /// A change of state of the app.
  static const int lifecycleRank = 2;

  /// The start of a visit.
  static const int enterRank = 3;

  /// A step of the screen on top: a scroll, a section, an error.
  static const int screenRank = 4;
  final ReplayEvent event;
  final int rank;
  int order = 0;

  _Step({required this.event, required this.rank});

  static int compare(_Step a, _Step b) {
    final byTime = a.event.at.compareTo(b.event.at);
    if (byTime != 0) return byTime;
    final byRank = a.rank.compareTo(b.rank);
    return byRank != 0 ? byRank : a.order.compareTo(b.order);
  }
}
