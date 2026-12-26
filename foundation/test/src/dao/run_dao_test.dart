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
  const totals = RunTotals(
    duration: Duration(minutes: 10),
    activeTime: Duration(minutes: 6),
    batteryConsumed: 3,
    chargingTime: Duration.zero,
    networkChanges: 1,
    offlineTime: Duration(minutes: 2),
    lifecycleSwitches: 4,
  );
  late AnalytikaDaos daos;

  setUp(() => (daos = AnalytikaDaos()).initialize(isInMemory: true));

  tearDown(() => daos.dispose());

  test('a record writes the totals and the changes in one go', () {
    // Arrange
    final id = addRun(daos: daos);
    final at = day.add(const Duration(minutes: 10));

    // Act
    daos.runs.record(
      id: id,
      at: at,
      isForeground: false,
      totals: totals,
      changes: [RunChangeRowDraft(runId: id, at: at, kind: 'network', value: 'wifi')],
    );

    // Assert
    final run = daos.runs.key(id).get();
    expect(run?.lastSeenAt, at);
    expect(run?.isForeground, isFalse);
    expect(run?.activeTime, const Duration(minutes: 6));
    expect(run?.lifecycleSwitches, 4);
    expect(daos.runs.key(id).changes().single.value, 'wifi');
  });

  test('a run still running is closed the way it was last seen', () {
    // Arrange
    final id = addRun(daos: daos, isForeground: false);
    daos.runs.record(id: id, at: day.add(const Duration(minutes: 3)), isForeground: false, totals: totals);

    // Act
    final isClosed = daos.runs.closeStopped();

    // Assert
    final run = daos.runs.key(id).get();
    expect(isClosed, isTrue);
    expect(run?.ending, AnalytikaRunEnding.stoppedInBackground);
    expect(run?.endedAt, day.add(const Duration(minutes: 3)));
    expect(daos.runs.closeStopped(), isFalse);
  });

  test('the changes of a kind are read within the bounds', () {
    // Arrange
    final id = addRun(daos: daos);
    daos.runs.record(
      id: id,
      at: day,
      isForeground: true,
      totals: totals,
      changes: [1, 2, 3]
          .map(
            (minutes) => RunChangeRowDraft(
              runId: id,
              at: day.add(Duration(minutes: minutes)),
              kind: 'battery',
              value: '$minutes',
            ),
          )
          .toList(),
    );

    // Act
    final changes = daos.runs.key(id).changes(kind: 'battery', from: day.add(const Duration(minutes: 2)));

    // Assert
    expect(changes.map((change) => change.value).toList(), ['2', '3']);
  });

  test('an ended run counts in the statistics', () {
    // Arrange
    final id = addRun(daos: daos);
    daos.runs.record(id: id, at: day, isForeground: true, totals: totals);

    // Act
    daos.runs.end(id: id, at: day.add(const Duration(minutes: 10)), ending: AnalytikaRunEnding.closed);

    // Assert
    expect(daos.runs.key(id).get()?.ending, AnalytikaRunEnding.closed);
    expect(daos.runs.latestFirst().single.id, id);
    expect(daos.runs.statistics().runs, 1);
  });
  test('a run is described and its start written once the platform knows them', () {
    // Arrange
    final id = addRun(daos: daos);
    const app = RunApp(name: 'Shop', buildMode: AnalytikaBuildMode.release);
    const device = RunDevice(platform: RunPlatform.iOS, model: 'iPhone');
    final start = RunStart(localTime: day, utcOffset: const Duration(hours: 1), batteryLevel: 80);

    // Act
    daos.runs
      ..describe(id: id, app: app, device: device)
      ..writeStart(id: id, start: start);

    // Assert
    final run = daos.runs.key(id).get();
    expect(run?.app.name, 'Shop');
    expect(run?.device.model, 'iPhone');
    expect(run?.start.batteryLevel, 80);
  });

  test('a run stopped in the background closes the visits it left open', () {
    // Arrange
    final id = addRun(daos: daos, isForeground: false);
    final seen = day.add(const Duration(minutes: 3));
    daos.runs.record(id: id, at: seen, isForeground: false, totals: totals);
    final visit = addVisit(
      daos: daos,
      session: addSession(daos: daos, run: id),
    );

    // Act
    daos.runs.closeStopped();

    // Assert
    final row = daos.visits.key(visit).get();
    expect(row?.exit, ScreenExit.background);
    expect(row?.closedAt, seen);
  });

  test('the changes of a kind are read up to an end', () {
    // Arrange
    final id = addRun(daos: daos);
    daos.runs.record(
      id: id,
      at: day,
      isForeground: true,
      totals: totals,
      changes: [1, 2, 3]
          .map(
            (minutes) => RunChangeRowDraft(
              runId: id,
              at: day.add(Duration(minutes: minutes)),
              kind: 'battery',
              value: '$minutes',
            ),
          )
          .toList(),
    );

    // Act
    final changes = daos.runs.key(id).changes(kind: 'battery', from: day, to: day.add(const Duration(minutes: 2)));

    // Assert
    expect(changes.map((change) => change.value).toList(), ['1', '2']);
  });
}
