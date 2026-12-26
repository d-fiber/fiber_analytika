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
import 'package:fiber_observable/fiber_observable.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/dao_harness.dart';

void main() {
  late AnalytikaTables tables;
  late AnalytikaDaos daos;

  setUp(() async {
    tables = AnalytikaTables();
    await tables.initialize(isInMemory: true);
    daos = AnalytikaDaos(tables: tables);
    await daos.initialize();
  });

  tearDown(() => daos.dispose());

  test('the same context gets the same row twice in a row', () {
    // Arrange
    const context = AnalytikaContext(locale: 'fr-FR');

    // Act
    final first = daos.contexts.rowOf(context);
    final second = daos.contexts.rowOf(const AnalytikaContext(locale: 'fr-FR'));

    // Assert
    expect(second, first);
  });

  test('the first time of an event read from the events kept moves on once its session is deleted', () {
    // Arrange
    const paid = AnalytikaEventName('paid');
    final old = addSession(daos: daos);
    final kept = addSession(daos: daos, at: day.add(const Duration(days: 31)));
    daos.events
      ..insert(sessionId: old, visitId: null, at: day, name: paid, fields: const {})
      ..insert(sessionId: kept, visitId: null, at: day.add(const Duration(days: 31)), name: paid, fields: const {});
    final before = daos.events.firstAt(paid);

    // Act
    daos.purge.sessions(keep: null, before: day.add(const Duration(days: 1))).delete();

    // Assert
    expect(before, day);
    expect(daos.events.firstAt(paid), day.add(const Duration(days: 31)));
  });

  test('the first session is kept until a purge deletes it', () {
    // Arrange
    addSession(daos: daos);
    final isKeptBefore = daos.sessions.isFirstKept();

    // Act
    daos.purge.sessions(keep: null).delete();

    // Assert
    expect(isKeptBefore, isTrue);
    expect(daos.sessions.isFirstKept(), isFalse);
  });

  test('the heatmaps are counted anew from the taps kept', () {
    // Arrange
    final session = addSession(daos: daos);
    final visit = addVisit(daos: daos, session: session);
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
      addSession(daos: daos);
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
    expect(daos.sessions.all.count(), 0);
  });

  test('dispose releases the lease of the tables', () async {
    // Arrange
    final other = AnalytikaDaos();
    await other.initialize(isInMemory: true);

    // Act
    await other.dispose();

    // Assert
    expect(() => other.sessions.all.count(), throwsA(isA<NotInitializedError>()));
    expect(other.isInitialized.value, isFalse);
  });

  test('isInitialized turns true once initialize completes', () async {
    // Arrange
    final other = AnalytikaDaos();
    final isInitializedBefore = other.isInitialized.value;

    // Act
    await other.initialize(isInMemory: true);

    // Assert
    expect(isInitializedBefore, isFalse);
    expect(other.isInitialized.value, isTrue);
    await other.dispose();
  });

  test('a transaction before initialize throws a NotInitializedError', () {
    // Arrange
    final other = AnalytikaDaos();

    // Act
    void act() => other.transaction(() => 0);

    // Assert
    expect(act, throwsA(isA<NotInitializedError>()));
  });
}
