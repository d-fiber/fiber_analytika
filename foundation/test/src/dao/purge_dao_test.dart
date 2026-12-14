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

  setUp(() async => daos = await AnalytikaDaos.inMemory());

  tearDown(() => daos.close());

  test('the sessions and runs before a time go, the current ones stay', () {
    // Arrange
    final old = addSession(daos);
    final current = addSession(daos);
    final oldRun = addRun(daos);
    final currentRun = addRun(daos);

    // Act
    final count = daos.purge.deleteSessions(
      keep: current,
      keepRun: currentRun,
      before: day.add(const Duration(days: 1)),
    );

    // Assert
    expect(count, const PurgeCount(sessions: 1, runs: 1));
    expect(daos.sessions.find(old), isNull);
    expect(daos.sessions.find(current), isNotNull);
    expect(daos.runs.find(oldRun), isNull);
    expect(daos.runs.find(currentRun), isNotNull);
  });

  test('nothing to delete gives an empty count', () {
    // Arrange
    final current = addSession(daos);

    // Act
    final count = daos.purge.deleteSessions(keep: current);

    // Assert
    expect(count.isEmpty, isTrue);
  });

  test('the heatmaps lose the taps of the sessions deleted', () {
    // Arrange
    final session = addSession(daos);
    daos.interactions.insert(
      sessionId: session,
      visitId: addVisit(daos, session: session),
      at: day,
      draft: const InteractionDraft(kind: InteractionKind.tap, x: 0, y: 0),
    );
    daos.insights.rebuildHeatmaps();

    // Act
    daos.purge.deleteSessions(keep: null);

    // Assert
    expect(daos.insights.heatmapCells(const ScreenName('/')), isEmpty);
  });
}
