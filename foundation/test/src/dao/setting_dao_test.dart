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

  test('the settings are read back by their key in one query', () {
    // Arrange
    daos.settings.key(AnalytikaSetting.sessionCount).save('3');
    daos.settings.key(AnalytikaSetting.firstVersion).save('1.2.0');

    // Act
    final values = daos.settings.all.get();

    // Assert
    expect(values, {AnalytikaSetting.sessionCount: '3', AnalytikaSetting.firstVersion: '1.2.0'});
  });

  test('a key written by a later version is left out', () {
    // Arrange
    tables.settings.insert(const SettingRow(key: 'later', value: 'x'));

    // Act
    final values = daos.settings.all.get();

    // Assert
    expect(values, isEmpty);
  });

  test('a value saved once keeps the first one', () {
    // Arrange
    final isFirst = daos.settings.key(AnalytikaSetting.firstVersion).insert('1.0.0');

    // Act
    final isSecond = daos.settings.key(AnalytikaSetting.firstVersion).insert('2.0.0');

    // Assert
    expect(isFirst, isTrue);
    expect(isSecond, isFalse);
    expect(daos.settings.all.get()[AnalytikaSetting.firstVersion], '1.0.0');
  });

  test('the sessions and launches of one day add up in one row', () {
    // Arrange
    daos.settings.countDay(day: 20261130, sessions: 1);

    // Act
    daos.settings.countDay(day: 20261130, launches: 2);

    // Assert
    final day = daos.settings.days().single;
    expect(day.day, 20261130);
    expect(day.sessions, 1);
    expect(day.launches, 2);
  });

  test('the days are read the oldest first', () {
    // Arrange
    daos.settings
      ..countDay(day: 20261201, sessions: 1)
      ..countDay(day: 20261129, sessions: 1);

    // Act
    final days = daos.settings.days();

    // Assert
    expect(days.map((row) => row.day).toList(), [20261129, 20261201]);
  });
}
