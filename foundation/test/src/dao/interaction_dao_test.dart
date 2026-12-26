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
  const save = AnalytikaTarget(label: 'save', source: TargetSource.id);
  late AnalytikaDaos daos;
  late SessionId session;
  late VisitId visit;

  setUp(() async {
    daos = AnalytikaDaos();
    await daos.initialize(isInMemory: true);
    session = addSession(daos: daos);
    visit = addVisit(daos: daos, session: session, screen: const ScreenName('/a'));
  });

  tearDown(() => daos.dispose());

  void interact(InteractionDraft draft) =>
      daos.interactions.insert(sessionId: session, visitId: visit, at: day, draft: draft);

  test('an interaction is read back with the screen of its visit', () {
    // Arrange
    interact(
      const InteractionDraft(kind: InteractionKind.search, amount: 4, detail: InteractionDetail(resultCount: 12)),
    );

    // Act
    final line = daos.interactions.session(session).lines().single;

    // Assert
    expect(line.kind, InteractionKind.search);
    expect(line.screen, const ScreenName('/a'));
    expect(line.amount, 4);
    expect(line.detail?.resultCount, 12);
  });

  test('the taps on a widget named by an id are counted by its label', () {
    // Arrange
    interact(const InteractionDraft(kind: InteractionKind.tap, target: save));
    interact(const InteractionDraft(kind: InteractionKind.longPress, target: save));
    interact(const InteractionDraft(kind: InteractionKind.deadTap));

    // Act
    final counts = daos.interactions.tapCounts();

    // Assert
    expect(counts.single.key, 'save');
    expect(counts.single.value, 2);
    expect(daos.interactions.kind(InteractionKind.deadTap).count(), 1);
    expect(daos.interactions.tapsOn(const ['save']), hasLength(2));
  });

  test('the interactions of some kinds are read in their order', () {
    // Arrange
    interact(const InteractionDraft(kind: InteractionKind.tap, target: save));
    interact(const InteractionDraft(kind: InteractionKind.search, amount: 2));
    interact(const InteractionDraft(kind: InteractionKind.rageTap));

    // Act
    final rows = daos.interactions
        .kinds(session: session, kinds: const [InteractionKind.tap, InteractionKind.rageTap])
        .get();

    // Assert
    expect(rows.map((row) => row.kind).toList(), const [InteractionKind.tap, InteractionKind.rageTap]);
    expect(daos.interactions.latestTaps(1).single.kind, InteractionKind.tap);
  });
}
