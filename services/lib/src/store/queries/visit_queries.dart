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
import 'package:fiber_services_analytika/src/model/frustration/frustration_score.dart';
import 'package:fiber_services_analytika/src/model/screen_performance.dart';
import 'package:fiber_services_analytika/src/model/screen_stats.dart';
import 'package:fiber_services_analytika/src/model/screen_visit.dart';
import 'package:fiber_services_analytika/src/model/scroll_depth.dart';
import 'package:fiber_services_analytika/src/model/section_stats.dart';
import 'package:fiber_services_analytika/src/model/section_visit.dart';
import 'package:fiber_services_analytika/src/store/queries/frustration_totals_score.dart';
import 'package:meta/meta.dart';

/// The reads of the visits of screens: the visits of a session with their
/// scrolls and sections, and what the visits of each screen add up to.
@internal
final class VisitQueries {
  final AnalytikaDaos _daos;

  /// The reads of the visits of [daos].
  const VisitQueries(AnalytikaDaos daos) : _daos = daos;

  /// The visits of the session [sessionId], in their order: its path.
  List<ScreenVisit> ofSession(SessionId sessionId) {
    final rows = _daos.visits.session(sessionId).get();
    if (rows.isEmpty) return const [];
    final ids = rows.map((row) => row.id).toList();
    final scrolls = _scrollsOf(ids);
    final sections = _sectionsOf(ids);
    return rows.map((row) => _visitOf(row: row, scrolls: scrolls, sections: sections)).toList();
  }

  /// The visit [id], `null` when no visit has it.
  ScreenVisit? byId(VisitId id) => switch (_daos.visits.key(id).get()) {
    final row? => _visitOf(row: row, scrolls: _scrollsOf([id]), sections: _sectionsOf([id])),
    null => null,
  };

  /// What the visits of [screen] add up to.
  ScreenStats statsOf(ScreenName screen) {
    final totals = _daos.visits.totals(screen);
    if (totals == null || totals.visits == 0) return ScreenStats.none(screen);
    return ScreenStats(
      screen: screen,
      visits: totals.visits,
      visibleTime: totals.visibleTime,
      taps: totals.taps,
      deadTaps: totals.deadTaps,
      rageTaps: totals.rageTaps,
      snackBars: totals.snackBars,
      fieldErrors: totals.fieldErrors,
      sectionsSeen: totals.sectionsSeen,
      frustration: _daos.insights
          .frustration(screen: screen, back: ScreenExit.back, quickBack: FrustrationScore.quickBackLimit)!
          .score,
      averageScrollDepth: totals.averageScroll,
      averageTimeToFirstInteraction: totals.averageFirstInteraction,
      exits: _exitsOf(screen),
    );
  }

  /// How often each section of [screen] was seen, the most seen first.
  List<SectionStats> sectionStatsOf(ScreenName screen) {
    final visits = _daos.visits.screen(screen).count();
    return _daos.visits
        .sectionTotals(screen)
        .map(
          (section) => SectionStats(
            section: section.name,
            visits: visits,
            shownVisits: section.shown,
            seenVisits: section.seen,
            visibleTime: section.visibleTime,
            averageTimeToSeen: section.averageSeenAt,
            averageOrder: section.averageOrder,
          ),
        )
        .toList();
  }

  /// The performance of each screen visited, the screen with the most
  /// janky frames first.
  List<ScreenPerformance> performance() {
    final errors = <ScreenName, int>{};
    final retries = <ScreenName, int>{};
    for (final failure in _daos.visits.failures(error: InteractionKind.errorShown, retry: InteractionKind.retry)) {
      final counts = failure.kind == InteractionKind.errorShown ? errors : retries;
      counts[failure.screen] = failure.count;
    }
    return _daos.visits
        .frames()
        .map(
          (screen) => ScreenPerformance(
            screen: screen.screen,
            visits: screen.visits,
            frames: screen.frames,
            jankyFrames: screen.jankyFrames,
            averageFirstFrame: screen.averageFirstFrame,
            worstFrame: screen.worstFrame,
            errors: errors[screen.screen] ?? 0,
            retries: retries[screen.screen] ?? 0,
          ),
        )
        .toList();
  }

  Map<ScreenExit, int> _exitsOf(ScreenName screen) => {
    for (final group in _daos.visits.exitCounts(screen))
      if (group.key case final exit?) exit: group.value,
  };

  Map<VisitId, List<ScrollDepth>> _scrollsOf(List<VisitId> ids) {
    final byVisit = <VisitId, List<ScrollDepth>>{};
    for (final row in _daos.visits.keys(ids).scrolls()) {
      (byVisit[row.visitId] ??= []).add(ScrollDepth(scrollable: row.scrollable, percent: row.maxPercent));
    }
    return byVisit;
  }

  Map<VisitId, List<SectionVisit>> _sectionsOf(List<VisitId> ids) {
    final byVisit = <VisitId, List<SectionVisit>>{};
    for (final row in _daos.visits.keys(ids).sections()) {
      (byVisit[row.visitId] ??= []).add(
        SectionVisit(
          section: row.name,
          firstVisibleAt: row.firstVisibleAt,
          seenAt: row.seenAt,
          visibleTime: row.visibleTime,
          order: row.order,
        ),
      );
    }
    return byVisit;
  }

  static ScreenVisit _visitOf({
    required VisitRow row,
    required Map<VisitId, List<ScrollDepth>> scrolls,
    required Map<VisitId, List<SectionVisit>> sections,
  }) => ScreenVisit(
    id: row.id.value,
    sessionId: row.sessionId,
    screen: row.screen,
    position: row.position,
    depth: row.depth,
    arguments: row.arguments?.values,
    parameters: row.parameters?.items ?? const [],
    arrival: row.arrival,
    openedAt: row.openedAt,
    closedAt: row.closedAt,
    exit: row.exit,
    activeTime: row.activeTime,
    visibleTime: row.visibleTime,
    timeToFirstInteraction: row.firstInteraction,
    firstFrame: row.firstFrame,
    maxScrollPercent: row.maxScroll,
    scrolls: scrolls[row.id] ?? const [],
    taps: row.taps,
    deadTaps: row.deadTaps,
    rageTaps: row.rageTaps,
    fieldsFocused: row.fieldsFocused,
    keyboardShows: row.keyboardShows,
    snackBars: row.snackBars,
    fieldErrors: row.fieldErrors,
    sectionsSeen: row.sectionsSeen,
    errorsShown: row.errorsShown,
    isPingPong: row.isPingPong,
    stableRender: row.stableRender,
    sections: sections[row.id] ?? const [],
    frames: row.frames,
    jankyFrames: row.jankyFrames,
    slowFrames: row.slowFrames,
    worstFrame: row.worstFrame,
    context: row.context?.context,
  );
}
