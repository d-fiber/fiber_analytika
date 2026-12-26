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
import 'package:flutter_test/flutter_test.dart';

import '../../support/dao_harness.dart';

final class _Counters implements VisitCounters {
  @override
  final VisitId id;

  _Counters(this.id);

  @override
  Duration get activeTime => const Duration(seconds: 4);

  @override
  Duration get visibleTime => const Duration(seconds: 3);

  @override
  Duration? get firstFrame => null;

  @override
  int? get maxScrollPercent => null;

  @override
  Duration? get firstInteraction => null;

  @override
  int get frames => 0;

  @override
  int get jankyFrames => 0;

  @override
  int get slowFrames => 0;

  @override
  Duration? get worstFrame => null;

  @override
  int get taps => 2;

  @override
  int get deadTaps => 0;

  @override
  int get rageTaps => 0;

  @override
  int get fieldsFocused => 0;

  @override
  int get keyboardShows => 0;

  @override
  int get snackBars => 0;

  @override
  int get fieldErrors => 0;

  @override
  int get sectionsSeen => 0;

  @override
  int get errorsShown => 0;

  @override
  Duration? get stableRender => null;
}

final class _Listener implements FeedListener {
  final List<AnalytikaTableSet> changes = [];

  @override
  void changed(AnalytikaTableSet changed) => changes.add(changed);

  @override
  void close() {}
}

void main() {
  const screen = ScreenName('/cart');
  late AnalytikaDaos daos;
  late AnalytikaFeed feed;
  late _Listener listener;
  late DaoScreenRecords records;

  setUp(() async {
    daos = AnalytikaDaos();
    await daos.initialize(isInMemory: true);
    feed = AnalytikaFeed();
    listener = _Listener();
    feed.add(listener);
    records = DaoScreenRecords(daos: daos, feed: feed, context: () => frenchPhone);
  });

  tearDown(() async {
    feed.close();
    await daos.dispose();
  });

  Future<AnalytikaTableSet> changes() async {
    await Future<void>.delayed(Duration.zero);
    return listener.changes.fold<AnalytikaTableSet>(
      AnalytikaTableSet.none,
      (all, changed) => AnalytikaTableSet(all.mask | changed.mask),
    );
  }

  test('a visit is written with the context of the moment and announced', () async {
    // Arrange
    final session = addSession(daos: daos);

    // Act
    late VisitId id;
    records.inTransaction(
      () => id = records.insertVisit(
        sessionId: session,
        screen: screen,
        position: 0,
        depth: 1,
        arrival: ScreenArrival.push,
        openedAt: day,
        isPingPong: false,
      ),
    );

    // Assert
    expect(daos.visits.key(id).get()?.screen, screen);
    expect(await changes(), AnalytikaTableSet.of([AnalytikaTable.visits, AnalytikaTable.paths]));
  });

  test('the counters of a visit are written, and its exit announces the paths', () async {
    // Arrange
    final visit = addVisit(
      daos: daos,
      session: addSession(daos: daos),
      screen: screen,
    );

    // Act
    records
      ..writeVisit(visit: _Counters(visit), isNotifying: false)
      ..writeVisit(visit: _Counters(visit))
      ..writeVisit(visit: _Counters(visit), exit: ScreenExit.back, closedAt: day);

    // Assert
    final row = daos.visits.key(visit).get();
    expect(row?.taps, 2);
    expect(row?.exit, ScreenExit.back);
    expect(await changes(), AnalytikaTableSet.of([AnalytikaTable.visits, AnalytikaTable.paths]));
  });

  test('the scrolls, the sections, the interactions and the session are written', () async {
    // Arrange
    final session = addSession(daos: daos);
    final visit = addVisit(daos: daos, session: session, screen: screen);

    // Act
    records
      ..saveScroll(visitId: visit, scrollable: const ScrollableName('list'), maxPercent: 80)
      ..saveSection(
        visitId: visit,
        name: const SectionName('total'),
        firstVisibleAt: Duration.zero,
        seenAt: const Duration(seconds: 1),
        visibleTime: const Duration(seconds: 2),
        order: 0,
      )
      ..insertInteraction(
        sessionId: session,
        visitId: visit,
        at: day,
        draft: const InteractionDraft(kind: InteractionKind.tap, x: 0.5, y: 0.5),
      )
      ..touchSession(id: session, endedAt: day.add(const Duration(minutes: 1)), activeTime: const Duration(minutes: 1))
      ..countTap(screen: screen, kind: InteractionKind.tap, x: 0.5, y: 0.5)
      ..countFeature(kind: FeatureKind.section, name: const FeatureName('total'), at: day, sessionId: session)
      ..insertReplay(sessionId: session, at: day, kind: ReplayKind.scroll, amount: 80);

    // Assert
    expect(daos.visits.keys([visit]).scrolls().single.maxPercent, 80);
    expect(daos.visits.keys([visit]).sections().single.name, const SectionName('total'));
    expect(daos.interactions.kind(InteractionKind.tap).count(), 1);
    expect(daos.sessions.key(session).get()?.activeTime, const Duration(minutes: 1));
    expect(daos.insights.heatmapCells(screen), isNotEmpty);
    expect(await changes(), AnalytikaTableSet.of([AnalytikaTable.interactions, AnalytikaTable.sessions]));
  });
}
