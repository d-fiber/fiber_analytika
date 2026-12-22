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
  const cart = ScreenName('/cart');
  late AnalytikaDaos daos;
  late SessionId session;

  setUp(() async {
    daos = await AnalytikaDaos.inMemory();
    session = addSession(daos);
  });

  tearDown(() => daos.close());

  test('a tap is counted in the cell of its position', () {
    // Arrange
    daos.insights.countInHeatmap(screen: cart, kind: InteractionKind.tap, x: 0.99, y: 0.99);

    // Act
    daos.insights.countInHeatmap(screen: cart, kind: InteractionKind.rageTap, x: 0.99, y: 0.99);

    // Assert
    final cell = daos.insights.heatmapCells(cart).single;
    expect(cell.cell, heatmapColumns * heatmapRows - 1);
    expect(cell.taps, 1);
    expect(cell.rageTaps, 1);
    expect(daos.insights.heatmapScreens(), const [cart]);
  });

  test('a kind a heatmap does not count writes no cell', () {
    // Arrange
    const kind = InteractionKind.search;

    // Act
    daos.insights.countInHeatmap(screen: cart, kind: kind, x: 0.5, y: 0.5);

    // Assert
    expect(daos.insights.heatmapCells(cart), isEmpty);
  });

  test('a feature counts every use and each session once', () {
    // Arrange
    const share = FeatureName('share');
    final other = addSession(daos);
    for (final id in [session, session, other]) {
      daos.insights.countFeature(kind: FeatureKind.trackedId, name: share, at: day, sessionId: id);
    }

    // Act
    final feature = daos.insights.features().single;

    // Assert
    expect(feature.uses, 3);
    expect(feature.sessions, 2);
  });

  test('the totals of a feature add up its uses in each session', () {
    // Arrange
    const share = FeatureName('share');
    final other = addSession(daos);
    final later = day.add(const Duration(hours: 1));
    daos.insights
      ..countFeature(kind: FeatureKind.trackedId, name: share, at: day, sessionId: session)
      ..countFeature(kind: FeatureKind.trackedId, name: share, at: later, sessionId: session)
      ..countFeature(kind: FeatureKind.trackedId, name: share, at: later, sessionId: other);

    // Act
    final totals = daos.insights.featureTotals().single;

    // Assert
    expect(totals.uses, 3);
    expect(totals.sessions, 2);
    expect(totals.firstAt, day);
    expect(totals.lastAt, later);
  });

  test('the totals of the features are read the one used by the most sessions first', () {
    // Arrange
    const share = FeatureName('share');
    const like = FeatureName('like');
    final other = addSession(daos);
    daos.insights
      ..countFeature(kind: FeatureKind.key, name: share, at: day, sessionId: session)
      ..countFeature(kind: FeatureKind.key, name: share, at: day, sessionId: session)
      ..countFeature(kind: FeatureKind.key, name: like, at: day, sessionId: session)
      ..countFeature(kind: FeatureKind.key, name: like, at: day, sessionId: other);

    // Act
    final names = [for (final totals in daos.insights.featureTotals()) totals.name];

    // Assert
    expect(names, [like, share]);
  });

  test('the steps of a replay are read in their order', () {
    // Arrange
    daos.insights
      ..insertReplay(sessionId: session, at: day, kind: ReplayKind.scroll, name: 'list', amount: 50)
      ..insertReplay(sessionId: session, at: day, kind: ReplayKind.fieldErrors, amount: 2);

    // Act
    final steps = daos.insights.replayOf(session);

    // Assert
    expect([for (final step in steps) step.kind], const [ReplayKind.scroll, ReplayKind.fieldErrors]);
  });

  test('the screens a session ended on are counted', () {
    // Arrange
    addVisit(daos, session: session, screen: cart);
    addVisit(daos, session: addSession(daos), screen: cart);

    // Act
    final last = daos.insights.lastScreens(current: session, count: 5);

    // Assert
    expect(last.single.screen, cart);
    expect(last.single.count, 1);
    expect(daos.insights.endings(null), isNotEmpty);
  });
}
