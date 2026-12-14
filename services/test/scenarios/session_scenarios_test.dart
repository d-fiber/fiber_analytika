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
import '../support/scenario_harness.dart';
import '../support/seed_screens.dart';

const AnalytikaOptions _oneMinute = AnalytikaOptions(sessionTimeout: Duration(minutes: 1));

void main() {
  group('lifecycle', () {
    testScenario(
      description:
          'an inactive app, as under a system dialog, still counts '
          'as active time',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(const Text('Home')));
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);

        // Act
        await tester.pump(const Duration(minutes: 1));

        // Assert
        expect(Analytika.sessions.all.value.single.activeTime, const Duration(minutes: 1));
      },
    );

    testScenario(
      description:
          'a return exactly at the session timeout starts a new '
          'session',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(const Text('Home')));
        goToBackground(tester);
        await tester.pump(const Duration(minutes: 1));

        // Act
        comeBack(tester);

        // Assert
        expect(Analytika.sessions.all.value, hasLength(2));
      },
      options: _oneMinute,
    );

    testScenario(
      description:
          'a return one millisecond before the session timeout keeps '
          'the session',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(const Text('Home')));
        goToBackground(tester);
        await tester.pump(const Duration(seconds: 59, milliseconds: 999));

        // Act
        comeBack(tester);

        // Assert
        expect(Analytika.sessions.all.value, hasLength(1));
      },
      options: _oneMinute,
    );

    testScenario(
      description: 'a hidden app that is never paused is in the background',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(const Text('Home')));
        tester.binding
          ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
          ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        await tester.pump(const Duration(minutes: 5));

        // Act
        tester.binding
          ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
          ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump(const Duration(seconds: 2));

        // Assert
        expect(Analytika.sessions.all.value.single.activeTime, const Duration(seconds: 2));
      },
    );

    testScenario(
      description: 'a very long session keeps its whole active time',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(const Text('Home')));

        // Act
        await tester.pump(const Duration(days: 40));

        // Assert
        expect(Analytika.sessions.all.value.single.activeTime, const Duration(days: 40));
        expect(latestVisits().single.activeTime, const Duration(days: 40));
      },
    );

    testScenario(
      description:
          'the visit on top is written when the app goes to the '
          'background, so a kill afterwards keeps its time',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(const Text('Home')));
        await tester.pump(const Duration(seconds: 12));

        // Act
        goToBackground(tester);

        // Assert
        final visit = rawRows('analytika_screen_visits').single;
        expect(visit['active_ms'], 12000);
        expect(rawRows('analytika_sessions').single['active_ms'], 12000);
      },
    );

    testScenario(
      description:
          'a kill with the app in the foreground keeps the visit as '
          'it was last written',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(const Text('Home')));

        // Act
        await tester.pump(const Duration(seconds: 12));

        // Assert
        final visit = rawRows('analytika_screen_visits').single;
        expect(visit['active_ms'], 0);
        expect(visit['closed_at'], isNull);
      },
    );
  });

  group('wall clock', () {
    late FakeClock time;
    late Directory folder;

    Future<void> launch() => withClock(time.clock, () {
      return startAnalytikaForTest(database: sqlite3.open(p.join(folder.path, 'app.sqlite')));
    });

    void at(void Function() body) => withClock(time.clock, body);

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      time = FakeClock(DateTime.utc(2026, 3, 29, 10));
      folder = Directory.systemTemp.createTempSync('analytika');
    });

    tearDown(() async {
      await withClock(time.clock, Analytika.dispose);
      folder.deleteSync(recursive: true);
    });

    test('a clock moved back never makes a time negative nor go back', () async {
      // Arrange
      await launch();
      at(() {
        seedScreen(screen: const ScreenName('/home'));
      });
      time.advance(const Duration(minutes: 5));
      at(() => Analytika.sessions.all.value);

      // Act
      time
        ..moveTo(DateTime.utc(2026, 3, 29, 9))
        ..advance(const Duration(minutes: 2));

      // Assert
      at(() {
        final session = Analytika.sessions.all.value.single;
        expect(session.activeTime, const Duration(minutes: 5));
        expect(session.endedAt!.isBefore(session.startedAt), isFalse);
        final visit = Analytika.screens.visits(session.id).value.single;
        expect(visit.activeTime, const Duration(minutes: 5));
      });
    });

    test('the time after a clock moved back is counted from the move', () async {
      // Arrange
      await launch();
      time.advance(const Duration(minutes: 5));
      at(() => Analytika.sessions.all.value);
      time.moveTo(DateTime.utc(2026, 3, 29, 9));
      at(() => Analytika.sessions.all.value);

      // Act
      time.advance(const Duration(minutes: 2));

      // Assert
      at(() {
        final session = Analytika.sessions.all.value.single;
        expect(session.activeTime, const Duration(minutes: 7));
        expect(session.endedAt, DateTime.utc(2026, 3, 29, 10, 7));
      });
    });

    test('a clock moved back between two launches gives no negative time '
        'since the previous session', () async {
      // Arrange
      await launch();
      time.advance(const Duration(minutes: 5));
      await withClock(time.clock, Analytika.dispose);
      time.moveTo(DateTime.utc(2026, 3, 29, 8));

      // Act
      await launch();

      // Assert
      at(() {
        final latest = Analytika.sessions.all.value.first;
        expect(latest.sincePrevious, Duration.zero);
      });
    });
  });
}
