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

import 'dart:io';

import 'package:clock/clock.dart';
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:fiber_services_analytika/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../support/fake_clock.dart';
import '../support/sample_events.dart';

/// When each session kept in the database of [folder] started, read
/// while the analytics are stopped.
List<DateTime> sessionStartsOn(Directory folder) {
  final database = sqlite3.open(p.join(folder.path, 'app.sqlite'));
  try {
    return [
      for (final row in database.select('SELECT started_at FROM analytika_sessions'))
        DateTime.fromMicrosecondsSinceEpoch(row['started_at'] as int, isUtc: true),
    ];
  } finally {
    database.close();
  }
}

void main() {
  late FakeClock time;
  late Directory folder;

  Future<void> launch() => withClock(time.clock, () {
    return startAnalytikaForTest(database: sqlite3.open(p.join(folder.path, 'app.sqlite')));
  });

  Future<void> stop() => withClock(time.clock, Analytika.dispose);

  T at<T>(T Function() body) => withClock(time.clock, body);

  List<DateTime> sessionStarts() => at(() => [for (final session in Analytika.sessions.all.value) session.startedAt]);

  void lifecycle(List<AppLifecycleState> states) =>
      at(() => states.forEach(TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged));

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    time = FakeClock(DateTime.utc(2026, 3, 1, 10));
    folder = Directory.systemTemp.createTempSync('analytika_clock');
  });

  tearDown(() async {
    await stop();
    folder.deleteSync(recursive: true);
  });

  group('retention', () {
    test('a session dated in the future is deleted at the next launch', () async {
      // Arrange
      time.moveTo(DateTime.utc(2030));
      await launch();
      await stop();
      time.moveTo(DateTime.utc(2026, 3, 1, 10));

      // Act
      await launch();

      // Assert
      expect(sessionStarts().where((start) => start.year == 2030), isEmpty);
    });

    test('a session dated less than a day ahead is kept', () async {
      // Arrange
      time.moveTo(DateTime.utc(2026, 3, 1, 22));
      await launch();
      await stop();
      time.moveTo(DateTime.utc(2026, 3, 1, 10));

      // Act
      await launch();

      // Assert
      expect(sessionStarts(), contains(DateTime.utc(2026, 3, 1, 22)));
    });

    test('a session started exactly the retention ago is kept', () async {
      // Arrange
      await launch();
      await stop();
      time.advance(const Duration(days: AnalytikaOptions.defaultRetentionDays));

      // Act
      await launch();

      // Assert
      expect(sessionStarts(), contains(DateTime.utc(2026, 3, 1, 10)));
    });

    test('a session started just over the retention ago is deleted', () async {
      // Arrange
      await launch();
      await stop();
      time.advance(const Duration(days: AnalytikaOptions.defaultRetentionDays, microseconds: 1));

      // Act
      await launch();

      // Assert
      expect(sessionStarts(), isNot(contains(DateTime.utc(2026, 3, 1, 10))));
    });
  });

  group('wrong reading of the clock', () {
    test('it does not delete the sessions of yesterday', () async {
      // Arrange
      await launch();
      trackEvent(const ProductAdded());
      await stop();
      time.advance(const Duration(days: 1));
      await launch();
      time.moveTo(DateTime.utc(2099));
      at(() => Analytika.sessions.all.value);
      time.moveTo(DateTime.utc(2026, 3, 2, 10, 1));

      // Act
      lifecycle([AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]);
      time.advance(const Duration(hours: 1));
      lifecycle([AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]);

      // Assert
      expect(at(() => Analytika.events.named(ProductAdded.eventName).count.value), 1);
    });

    test('the times written after it follow the clock again', () async {
      // Arrange
      await launch();
      time.moveTo(DateTime.utc(2099));
      at(() => Analytika.sessions.all.value);
      time.moveTo(DateTime.utc(2026, 3, 1, 10, 5));

      // Act
      at(() => trackEvent(const ProductAdded()));

      // Assert
      final tracked = at(() => Analytika.events.named(ProductAdded.eventName).value.single.at);
      expect(tracked, DateTime.utc(2026, 3, 1, 10, 5));
    });

    test('a session it started in the future is deleted at the next launch', () async {
      // Arrange
      await launch();
      time.moveTo(DateTime.utc(2099));
      lifecycle([AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]);
      time.advance(const Duration(hours: 1));
      lifecycle([AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]);
      time.moveTo(DateTime.utc(2026, 3, 1, 12));
      await stop();
      final before = sessionStartsOn(folder);

      // Act
      await launch();

      // Assert
      expect(before.where((start) => start.year == 2099), isNotEmpty);
      expect(sessionStarts().where((start) => start.year == 2099), isEmpty);
    });
  });
}
