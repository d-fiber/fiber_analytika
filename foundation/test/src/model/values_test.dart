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

import 'dart:convert';

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_analytika/src/columns/screen_parameters_column.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

enum _Color { red, blue }

void main() {
  test('the totals of a run count the time on battery and write their JSON', () {
    // Arrange
    const totals = RunTotals(
      duration: Duration(minutes: 10),
      activeTime: Duration(minutes: 6),
      batteryConsumed: 3,
      chargingTime: Duration(minutes: 4),
      networkChanges: 1,
      offlineTime: Duration(minutes: 2),
      lifecycleSwitches: 5,
    );
    const charged = RunTotals(
      duration: Duration(minutes: 1),
      activeTime: Duration.zero,
      batteryConsumed: 0,
      chargingTime: Duration(minutes: 2),
      networkChanges: 0,
      offlineTime: Duration.zero,
      lifecycleSwitches: 0,
    );

    // Act
    final json = totals.toJson();

    // Assert
    expect(totals.batteryTime, const Duration(minutes: 6));
    expect(charged.batteryTime, Duration.zero);
    expect(json, {
      'durationMs': 600000,
      'activeMs': 360000,
      'batteryConsumed': 3,
      'chargingMs': 240000,
      'networkChanges': 1,
      'offlineMs': 120000,
      'lifecycleSwitches': 5,
    });
    expect(totals, isNot(charged));
    expect(RunTotals.zero.batteryTime, Duration.zero);
  });

  test('the statistics of the runs give the battery per hour and the offline share', () {
    // Arrange
    const statistics = RunStatistics(
      runs: 2,
      totalDuration: Duration(hours: 2),
      totalActiveTime: Duration(hours: 1),
      totalOfflineTime: Duration(minutes: 30),
      batteryConsumed: 10,
      batteryTime: Duration(hours: 2),
    );
    const empty = RunStatistics(
      runs: 0,
      totalDuration: Duration.zero,
      totalActiveTime: Duration.zero,
      totalOfflineTime: Duration.zero,
      batteryConsumed: 0,
      batteryTime: Duration.zero,
    );

    // Act
    final perHour = statistics.batteryPerHour;

    // Assert
    expect(perHour, 5);
    expect(statistics.offlineShare, 0.25);
    expect(empty.batteryPerHour, isNull);
    expect(empty.offlineShare, 0);
    expect(statistics, isNot(empty));
  });

  test('the platform of the run follows the target platform', () {
    // Arrange
    final platforms = <RunPlatform>[];

    // Act
    for (final platform in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = platform;
      platforms.add(RunPlatform.current);
    }
    debugDefaultTargetPlatformOverride = null;

    // Assert
    expect(platforms, [
      RunPlatform.android,
      RunPlatform.fuchsia,
      RunPlatform.iOS,
      RunPlatform.linux,
      RunPlatform.macOS,
      RunPlatform.windows,
    ]);
  });

  test('a screen parameter reads back from its JSON, and a broken one is dropped', () {
    // Arrange
    const parameter = ScreenParameter(name: ScreenParameterName('id'), value: '42', source: ScreenParameterSource.path);
    const column = ScreenParametersColumn();

    // Act
    final read = ScreenParameter.fromJson(parameter.toJson());

    // Assert
    expect(read, parameter);
    expect(ScreenParameter.fromJson(const {'name': 'id'}), isNull);
    expect(column.fromSql(column.toSql(const ScreenParameterList([parameter]))).items, [parameter]);
    expect(column.fromSql(jsonEncode([1, parameter.toJson()])).items, [parameter]);
    expect(column.fromSql('{}').items, isEmpty);
  });

  test('the values read from JSON keep only what has the expected type', () {
    // Arrange
    const json = <String, Object?>{
      'n': 3.6,
      's': 'text',
      'b': true,
      'o': <String, Object?>{'k': 1},
    };

    // Act
    final values = [intOf(json['n']), doubleOf(json['n']), stringOf(json['s']), boolOf(json['b']), objectOf(json['o'])];

    // Assert
    expect(values, [
      3,
      3.6,
      'text',
      true,
      {'k': 1},
    ]);
    expect([intOf('x'), doubleOf('x'), stringOf(1), boolOf(1)], [null, null, null, null]);
    expect(objectOf(1), isEmpty);
    expect(enumNamed(values: _Color.values, name: 'blue'), _Color.blue);
    expect(enumNamed(values: _Color.values, name: 'green'), isNull);
    expect(enumNamed(values: _Color.values, name: 1), isNull);
    expect(timeOrNull(null), isNull);
    expect(timeOrNull(0), DateTime.utc(1970));
    expect(millisecondsOrNull(5), const Duration(milliseconds: 5));
    expect(millisecondsOrNull(null), isNull);
    expect(microsecondsOrNull(5), const Duration(microseconds: 5));
    expect(microsecondsOrNull('5'), isNull);
    expect(averageMillisecondsOrNull(1.5), const Duration(microseconds: 1500));
    expect(averageMillisecondsOrNull(null), isNull);
    expect(decodeObject('{"a":1}'), {'a': 1});
    expect(stringsOf(['a', 1, 'b']), ['a', 'b']);
    expect(stringsOf('a'), isEmpty);
  });

  test('a value is made encodable', () {
    // Arrange
    final values = <Object?>[
      DateTime.utc(2026),
      const Duration(seconds: 1),
      _Color.red,
      {1, 2},
      7,
    ];

    // Act
    final encoded = [for (final value in values) encodable(value)];

    // Assert
    expect(encoded, [
      '2026-01-01T00:00:00.000Z',
      1000000,
      'red',
      [1, 2],
      '7',
    ]);
  });

  test('the slow screens count their slow frames per visit', () {
    // Arrange
    const screen = ScreenName('/');
    const slow = SlowScreen(screen: screen, visits: 2, frames: 10, slowFrames: 4);
    const unvisited = SlowScreen(screen: screen, visits: 0, frames: 0, slowFrames: 0);

    // Act
    final perVisit = slow.slowFramesPerVisit;

    // Assert
    expect(perVisit, 2);
    expect(unvisited.slowFramesPerVisit, 0);
    expect(slow, SlowScreen(screen: screen, visits: int.parse('2'), frames: 10, slowFrames: 4));
    expect(slow, isNot(unvisited));
  });

  test('the small values compare by their content', () {
    // Arrange
    const screen = ScreenName('/');

    final visits = int.parse('1');

    // Act
    final isSame = [
      ScreenTime(screen: screen, activeTime: Duration.zero, visits: visits) ==
          ScreenTime(screen: screen, activeTime: Duration.zero, visits: visits),
      ScreenCount(screen: screen, count: visits) == ScreenCount(screen: screen, count: visits),
      AnalytikaTarget(label: 'Pay $visits', source: TargetSource.id) ==
          AnalytikaTarget(label: 'Pay $visits', source: TargetSource.id),
    ];

    // Assert
    expect(isSame, [true, true, true]);
    expect(InteractionKind.tap.tapKind, TapKind.tap);
    expect(InteractionKind.doubleTap.tapKind, TapKind.doubleTap);
    expect(InteractionKind.longPress.tapKind, TapKind.longPress);
    expect(InteractionKind.deadTap.tapKind, TapKind.deadTap);
    expect(InteractionKind.search.tapKind, isNull);
  });

  test('a failed write is logged and never thrown', () {
    // Arrange
    var isWritten = false;

    // Act
    guardWrite(action: 'write', write: () => throw StateError('closed'));
    guardWrite(action: 'write', write: () => isWritten = true);

    // Assert
    expect(isWritten, isTrue);
  });
}
