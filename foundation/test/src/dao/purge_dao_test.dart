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

  setUp(() => (daos = AnalytikaDaos()).initialize(isInMemory: true));

  tearDown(() => daos.dispose());

  test('the sessions and runs before a time go, the current ones stay', () {
    // Arrange
    final old = addSession(daos: daos);
    final current = addSession(daos: daos);
    final oldRun = addRun(daos: daos);
    final currentRun = addRun(daos: daos);

    // Act
    final count = daos.purge
        .sessions(keep: current, keepRun: currentRun, before: day.add(const Duration(days: 1)))
        .delete();

    // Assert
    expect(count, const PurgeCount(sessions: 1, runs: 1));
    expect(daos.sessions.key(old).get(), isNull);
    expect(daos.sessions.key(current).get(), isNotNull);
    expect(daos.runs.key(oldRun).get(), isNull);
    expect(daos.runs.key(currentRun).get(), isNotNull);
  });

  test('nothing to delete gives an empty count', () {
    // Arrange
    final current = addSession(daos: daos);

    // Act
    final count = daos.purge.sessions(keep: current).delete();

    // Assert
    expect(count.isEmpty, isTrue);
  });

  test('the heatmaps lose the taps of the sessions deleted', () {
    // Arrange
    final session = addSession(daos: daos);
    daos.interactions.insert(
      sessionId: session,
      visitId: addVisit(daos: daos, session: session),
      at: day,
      draft: const InteractionDraft(kind: InteractionKind.tap, x: 0, y: 0),
    );
    daos.insights.rebuildHeatmaps();

    // Act
    daos.purge.sessions(keep: null).delete();

    // Assert
    expect(daos.insights.heatmapCells(const ScreenName('/')), isEmpty);
  });

  test('the uses of the features go with their sessions', () {
    // Arrange
    final old = addSession(daos: daos);
    final current = addSession(daos: daos, at: day.add(const Duration(days: 31)));
    daos.insights
      ..countFeature(kind: FeatureKind.key, name: const FeatureName('old'), at: day, sessionId: old)
      ..countFeature(
        kind: FeatureKind.key,
        name: const FeatureName('share'),
        at: day.add(const Duration(days: 31)),
        sessionId: current,
      );

    // Act
    daos.purge.sessions(keep: null, before: day.add(const Duration(days: 1))).delete();

    // Assert
    final features = daos.insights.featureTotals();
    expect(features.single.name, const FeatureName('share'));
    expect(features.single.firstAt, day.add(const Duration(days: 31)));
  });

  test('the days of use before the cutoff go, its own day stays', () {
    // Arrange
    final cutoff = DateTime(2026, 12, 1, 12);
    daos.settings
      ..countDay(day: 20261130, sessions: 1)
      ..countDay(day: 20261201, sessions: 1)
      ..countDay(day: 20261202, sessions: 1);

    // Act
    daos.purge.sessions(keep: null, before: cutoff).delete();

    // Assert
    expect(daos.settings.days().map((row) => row.day).toList(), [20261201, 20261202]);
  });

  test('a clearing of every session keeps the days of use', () {
    // Arrange
    daos.settings.countDay(day: 20261130, sessions: 1);

    // Act
    daos.purge.sessions(keep: null).delete();

    // Assert
    expect(daos.settings.days().single.day, 20261130);
  });

  test('the sessions, runs and days after the upper bound go with the old ones', () {
    // Arrange
    final kept = addSession(daos: daos, at: day.add(const Duration(days: 2)));
    final future = addSession(daos: daos, at: day.add(const Duration(days: 400)));
    final futureRun = addRun(daos: daos, at: day.add(const Duration(days: 400)));
    daos.settings
      ..countDay(day: 20261202, sessions: 1)
      ..countDay(day: 20280101, sessions: 1);

    // Act
    final count = daos.purge
        .sessions(keep: null, before: day.add(const Duration(days: 1)), after: day.add(const Duration(days: 3)))
        .delete();

    // Assert
    expect(count, const PurgeCount(sessions: 1, runs: 1));
    expect(daos.sessions.key(kept).get(), isNotNull);
    expect(daos.sessions.key(future).get(), isNull);
    expect(daos.runs.key(futureRun).get(), isNull);
    expect(daos.settings.days().map((row) => row.day).toList(), [20261202]);
  });

  test('a session started exactly at the cutoff stays', () {
    // Arrange
    final boundary = addSession(daos: daos, at: day);

    // Act
    daos.purge.sessions(keep: null, before: day, after: day).delete();

    // Assert
    expect(daos.sessions.key(boundary).get(), isNotNull);
  });

  test('the session kept and the run kept stay even after the upper bound', () {
    // Arrange
    final current = addSession(daos: daos, at: day.add(const Duration(days: 400)));
    final currentRun = addRun(daos: daos, at: day.add(const Duration(days: 400)));

    // Act
    daos.purge
        .sessions(keep: current, keepRun: currentRun, before: day, after: day.add(const Duration(days: 1)))
        .delete();

    // Assert
    expect(daos.sessions.key(current).get(), isNotNull);
    expect(daos.runs.key(currentRun).get(), isNotNull);
  });
}
