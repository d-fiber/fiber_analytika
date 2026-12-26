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
  const paid = AnalytikaEventName('paid');
  const opened = AnalytikaEventName('opened');
  late AnalytikaDaos daos;
  late SessionId session;

  setUp(() async {
    daos = AnalytikaDaos();
    await daos.initialize(isInMemory: true);
    session = addSession(daos: daos);
  });

  tearDown(() => daos.dispose());

  void track({required AnalytikaEventName name, required int minutes}) => daos.events.insert(
    sessionId: session,
    visitId: null,
    at: day.add(Duration(minutes: minutes)),
    name: name,
    fields: {'minutes': minutes},
  );

  test('the events are read in the order of the filter', () {
    // Arrange
    track(name: paid, minutes: 1);
    track(name: opened, minutes: 2);
    track(name: paid, minutes: 3);

    // Act
    final lines = daos.events.where(const EventFilter(names: [paid], isNewestFirst: true)).get();

    // Assert
    expect(lines.map((line) => line.fields.values['minutes']).toList(), [3, 1]);
  });

  test('a page after an event takes the events past it', () {
    // Arrange
    track(name: paid, minutes: 1);
    track(name: paid, minutes: 2);
    track(name: paid, minutes: 3);
    final first = daos.events.where(const EventFilter()).get(limit: 1);

    // Act
    final next = daos.events.where(EventFilter(afterId: first.single.id)).get(limit: 1);

    // Assert
    expect(next.single.fields.values['minutes'], 2);
  });

  test('the count stops at the limit and the bounds take a time range', () {
    // Arrange
    track(name: paid, minutes: 1);
    track(name: paid, minutes: 2);
    track(name: paid, minutes: 3);

    // Act
    final limited = daos.events.where(const EventFilter()).count(limit: 2);
    final ranged = daos.events
        .where(EventFilter(from: day.add(const Duration(minutes: 2)), to: day.add(const Duration(minutes: 3))))
        .count();

    // Assert
    expect(limited, 2);
    expect(ranged, 1);
    expect(daos.events.where(EventFilter(session: session)).exists(), isTrue);
  });

  test('the events are counted by name, and their occurrences found', () {
    // Arrange
    track(name: paid, minutes: 1);
    track(name: paid, minutes: 2);
    track(name: opened, minutes: 3);

    // Act
    final counts = {for (final group in daos.events.nameCounts()) group.key: group.value};

    // Assert
    expect(counts, {paid: 2, opened: 1});
    expect(daos.events.occurrences(const [opened]).single.first, session);
  });
}
