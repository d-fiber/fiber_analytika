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

  test('a session is read back with the setup it started in', () {
    // Arrange
    final id = addSession(daos: daos);

    // Act
    final row = daos.sessions.key(id).get();

    // Assert
    expect(row?.startedAt, day);
    expect(row?.context?.context, frenchPhone);
  });

  test('the latest end is the start of a session that never ended', () {
    // Arrange
    addSession(daos: daos);

    // Act
    final end = daos.sessions.lastEnd();

    // Assert
    expect(end, day);
  });

  test('a touch writes the end and the active time', () {
    // Arrange
    final id = addSession(daos: daos);
    final end = day.add(const Duration(minutes: 5));

    // Act
    daos.sessions.touch(id: id, endedAt: end, activeTime: const Duration(minutes: 4));

    // Assert
    expect(daos.sessions.lastEnd(), end);
    expect(daos.sessions.key(id).get()?.activeTime, const Duration(minutes: 4));
    expect(daos.sessions.averageActiveTime(), const Duration(minutes: 4));
  });

  test('what is learned of a session is written on its row', () {
    // Arrange
    final id = addSession(daos: daos);

    // Act
    daos.sessions
      ..setEntrySource(id: id, source: EntrySource.deepLink)
      ..setColdStart(id: id, coldStart: const Duration(milliseconds: 420))
      ..setAppVersion(id: id, version: '1.2.0');

    // Assert
    final row = daos.sessions.key(id).get();
    expect(row?.entrySource, EntrySource.deepLink);
    expect(row?.coldStart, const Duration(milliseconds: 420));
    expect(daos.sessions.latestAppVersion(), '1.2.0');
  });

  test('the sessions are read the latest first, within the bounds', () {
    // Arrange
    final early = addSession(daos: daos, at: day);
    final middle = addSession(daos: daos, at: day.add(const Duration(hours: 1)));
    addSession(daos: daos, at: day.add(const Duration(hours: 2)));

    // Act
    final rows = daos.sessions.latestFirst(from: day, to: day.add(const Duration(hours: 2)));

    // Assert
    expect(rows.map((row) => row.id).toList(), [middle, early]);
  });

  test('a limit keeps the latest sessions only', () {
    // Arrange
    addSession(daos: daos);
    final latest = addSession(daos: daos);

    // Act
    final rows = daos.sessions.latestFirst(limit: 1);

    // Assert
    expect(rows.map((row) => row.id).toList(), [latest]);
    expect(daos.sessions.all.count(), 2);
    expect(daos.sessions.startTimes(), [day, day]);
  });
}
