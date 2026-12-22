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

import 'support/dao_harness.dart';

void main() {
  late AnalytikaTables tables;
  late AnalytikaDaos daos;

  setUp(() async {
    tables = await AnalytikaTables.inMemory();
    daos = AnalytikaDaos(tables);
  });

  tearDown(() => daos.close());

  test('the same context gets the same row twice in a row', () {
    // Arrange
    const context = AnalytikaContext(locale: 'fr-FR');

    // Act
    final first = daos.contexts.rowOf(context);
    final second = daos.contexts.rowOf(const AnalytikaContext(locale: 'fr-FR'));

    // Assert
    expect(second, first);
  });

  test('the first time of an event is kept once', () {
    // Arrange
    final session = addSession(daos);
    const paid = AnalytikaEventName('paid');
    daos.events.insert(sessionId: session, visitId: null, at: day, name: paid, fields: const {});

    // Act
    daos.events.insert(
      sessionId: session,
      visitId: null,
      at: day.add(const Duration(days: 1)),
      name: paid,
      fields: const {'items': 2},
    );

    // Assert
    expect(daos.events.firstOf(paid)?.at, day);
    expect(daos.events.count(filter: const EventFilter()), 2);
  });

  test('the first time of an event read from the events kept moves on once its session is deleted', () {
    // Arrange
    const paid = AnalytikaEventName('paid');
    final old = addSession(daos);
    final kept = addSession(daos, at: day.add(const Duration(days: 31)));
    daos.events
      ..insert(sessionId: old, visitId: null, at: day, name: paid, fields: const {})
      ..insert(sessionId: kept, visitId: null, at: day.add(const Duration(days: 31)), name: paid, fields: const {});
    final before = daos.events.firstAt(paid);

    // Act
    daos.purge.deleteSessions(keep: null, before: day.add(const Duration(days: 1)));

    // Assert
    expect(before, day);
    expect(daos.events.firstAt(paid), day.add(const Duration(days: 31)));
  });

  test('the first session is kept until a purge deletes it', () {
    // Arrange
    addSession(daos);
    final isKeptBefore = daos.sessions.isFirstKept();

    // Act
    daos.purge.deleteSessions(keep: null);

    // Assert
    expect(isKeptBefore, isTrue);
    expect(daos.sessions.isFirstKept(), isFalse);
  });

  test('the heatmaps are counted anew from the taps kept', () {
    // Arrange
    final session = addSession(daos);
    final visit = addVisit(daos, session: session);
    for (final kind in [InteractionKind.tap, InteractionKind.deadTap]) {
      daos.interactions.insert(
        sessionId: session,
        visitId: visit,
        at: day,
        draft: InteractionDraft(kind: kind, x: 0.01, y: 0.01),
      );
    }

    // Act
    daos.insights.rebuildHeatmaps();

    // Assert
    final cell = daos.insights.heatmapCells(const ScreenName('/')).single;
    expect(cell.cell, 0);
    expect(cell.taps, 1);
    expect(cell.deadTaps, 1);
  });

  test('a transaction that throws keeps none of its writes', () {
    // Arrange
    void write() => daos.transaction<void>(() {
      addSession(daos);
      throw const FormatException('stop');
    });

    // Act
    Object? failure;
    try {
      write();
    } on FormatException catch (error) {
      failure = error;
    }

    // Assert
    expect(failure, isFormatException);
    expect(daos.sessions.count(), 0);
  });

  test('close releases the lease of the tables', () async {
    // Arrange
    final other = AnalytikaDaos(await AnalytikaTables.inMemory());

    // Act
    other.close();

    // Assert
    expect(() => other.sessions.count(), throwsA(anything));
  });
}
