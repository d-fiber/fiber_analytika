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

void main() {
  late AnalytikaDaos daos;
  late SessionId session;

  setUp(() async {
    daos = AnalytikaDaos();
    await daos.initialize(isInMemory: true);
    session = addSession(daos: daos);
  });

  tearDown(() => daos.dispose());

  test('the counters of a visit are written and read back', () {
    // Arrange
    final visit = addVisit(daos: daos, session: session);
    final counters = _Counters(visit)
      ..taps = 3
      ..rageTaps = 1
      ..worstFrame = const Duration(milliseconds: 40);

    // Act
    daos.visits.writeCounters(visit: counters, exit: ScreenExit.back, closedAt: day.add(const Duration(seconds: 30)));

    // Assert
    final row = daos.visits.key(visit).get();
    expect(row?.taps, 3);
    expect(row?.rageTaps, 1);
    expect(row?.activeTime, const Duration(seconds: 20));
    expect(row?.visibleTime, const Duration(seconds: 15));
    expect(row?.worstFrame, const Duration(milliseconds: 40));
    expect(row?.exit, ScreenExit.back);
    expect(row?.closedAt, day.add(const Duration(seconds: 30)));
  });

  test('a scroll and a section are kept once per visit, the last value '
      'winning', () {
    // Arrange
    final visit = addVisit(daos: daos, session: session);
    const list = ScrollableName('list');
    daos.visits.saveScroll(visitId: visit, scrollable: list, maxPercent: 40);

    // Act
    daos.visits
      ..saveScroll(visitId: visit, scrollable: list, maxPercent: 80)
      ..saveSection(
        visitId: visit,
        name: const SectionName('reviews'),
        firstVisibleAt: const Duration(seconds: 1),
        seenAt: const Duration(seconds: 2),
        visibleTime: const Duration(seconds: 3),
        order: 0,
      );

    // Assert
    expect(daos.visits.keys([visit]).scrolls().single.maxPercent, 80);
    expect(daos.visits.keys([visit]).sections().single.order, 0);
  });

  test('the path of a session follows the positions of its visits', () {
    // Arrange
    addVisit(daos: daos, session: session, screen: const ScreenName('/b'));
    addVisit(daos: daos, session: session, screen: const ScreenName('/a'), position: 1);

    // Act
    final paths = daos.visits.paths();

    // Assert
    expect(paths.map((step) => step.second).toList(), const [ScreenName('/b'), ScreenName('/a')]);
    expect(daos.visits.session(session).get(), hasLength(2));
    expect(daos.visits.latest(1).single.screen, const ScreenName('/a'));
  });

  test('the visits of a screen are counted by the way they ended', () {
    // Arrange
    const cart = ScreenName('/cart');
    final visit = addVisit(daos: daos, session: session, screen: cart);
    addVisit(daos: daos, session: session, screen: cart, position: 1);
    daos.visits.writeCounters(visit: _Counters(visit), exit: ScreenExit.back);

    // Act
    final exits = daos.visits.exitCounts(cart);

    // Assert
    expect(exits.single.key, ScreenExit.back);
    expect(exits.single.value, 1);
    expect(daos.visits.screen(cart).count(), 2);
    expect(daos.visits.totals(cart)?.visits, 2);
  });

  test('the openings of a screen give the session and the time', () {
    // Arrange
    const cart = ScreenName('/cart');
    addVisit(daos: daos, session: session, screen: cart);
    addVisit(daos: daos, session: session, position: 1);

    // Act
    final openings = daos.visits.openings(const [cart]);

    // Assert
    expect(openings.single.first, session);
    expect(openings.single.second, day);
  });

  test('the reports of the screens read every visit', () {
    // Arrange
    const screen = ScreenName('/cart');
    final session = addSession(daos: daos);
    final visit = addVisit(daos: daos, session: session, screen: screen);
    daos.visits.saveSection(
      visitId: visit,
      name: const SectionName('total'),
      firstVisibleAt: Duration.zero,
      seenAt: Duration.zero,
      visibleTime: const Duration(seconds: 1),
      order: 0,
    );

    // Act
    final sections = daos.visits.sectionTotals(screen);

    // Assert
    expect(sections, hasLength(1));
    expect(daos.visits.frames(), hasLength(1));
    expect(daos.visits.failures(error: InteractionKind.errorShown, retry: InteractionKind.retry), isA<List<Object>>());
    expect(daos.visits.topScreens(1), hasLength(1));
    expect(
      daos.insights.frustration(screen: screen, back: ScreenExit.back, quickBack: const Duration(seconds: 2)),
      isNotNull,
    );
    expect(daos.insights.slowScreens(), isA<List<SlowScreen>>());
  });
}

/// The counters of the visit [id], 20 seconds active and 15 visible.
final class _Counters implements VisitCounters {
  @override
  final VisitId id;
  @override
  Duration? firstFrame;
  @override
  int? maxScrollPercent;
  @override
  Duration? firstInteraction;
  @override
  int frames = 0;
  @override
  int jankyFrames = 0;
  @override
  int slowFrames = 0;
  @override
  Duration? worstFrame;
  @override
  int taps = 0;
  @override
  int deadTaps = 0;
  @override
  int rageTaps = 0;
  @override
  int fieldsFocused = 0;
  @override
  int keyboardShows = 0;
  @override
  int snackBars = 0;
  @override
  int fieldErrors = 0;
  @override
  int sectionsSeen = 0;
  @override
  int errorsShown = 0;
  @override
  Duration? stableRender;

  @override
  Duration get activeTime => const Duration(seconds: 20);

  @override
  Duration get visibleTime => const Duration(seconds: 15);

  _Counters(this.id);
}
