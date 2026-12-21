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

import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/analytika_harness.dart';

void main() {
  Future<void> goToBackground(WidgetTester tester) async {
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
  }

  Future<void> comeBack(WidgetTester tester) async {
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  testAnalytika(
    description: 'the time in the background is not active time',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(trackedApp(home: const Text('Home')));
      await tester.pump(const Duration(seconds: 10));
      await goToBackground(tester);
      await tester.pump(const Duration(minutes: 5));

      // Act
      await comeBack(tester);
      await tester.pump(const Duration(seconds: 4));

      // Assert
      final session = Analytika.sessions.all.value.single;
      expect(session.activeTime, const Duration(seconds: 14));
      expect(currentVisits().single.activeTime, const Duration(seconds: 14));
    },
  );

  testAnalytika(
    description: 'a return after the session timeout starts a new session',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(trackedApp(home: const Text('Home')));
      await tester.pump(const Duration(seconds: 3));
      await goToBackground(tester);
      await tester.pump(const Duration(minutes: 2));

      // Act
      await comeBack(tester);
      await tester.pump();

      // Assert
      final sessions = Analytika.sessions.all.value;
      expect(sessions, hasLength(2));
      expect(sessions.first.sincePrevious, const Duration(minutes: 2));
      expect(sessions.last.activeTime, const Duration(seconds: 3));
      final previousVisit = Analytika.screens.visits(sessions.last.id).value.single;
      expect(previousVisit.exit, ScreenExit.background);
      final resumed = Analytika.screens.visits(sessions.first.id).value.single;
      expect(resumed.arrival, ScreenArrival.resume);
      expect(resumed.screen, const ScreenName('/'));
    },
    options: const AnalytikaOptions(sessionTimeout: Duration(minutes: 1)),
  );

  testAnalytika(
    description: 'a session started a day after the launch deletes the sessions older than the retention',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(trackedApp(home: const Text('Home')));
      await goToBackground(tester);
      await tester.pump(const Duration(days: 8));

      // Act
      await comeBack(tester);
      await tester.pump();

      // Assert
      expect(Analytika.sessions.all.value.single.number, 2);
    },
    options: const AnalytikaOptions(retentionDays: 7),
  );

  testAnalytika(
    description: 'the launch session gets the time to the first frame',
    body: (tester) async {
      // Arrange
      final app = trackedApp(home: const Text('Home'));

      // Act
      await tester.pumpWidget(app);

      // Assert
      expect(Analytika.sessions.all.value.single.coldStart, isNotNull);
    },
  );

  testAnalytika(
    description: 'a session keeps the context of the device',
    body: (tester) async {
      // Arrange
      tester.view
        ..physicalSize = const Size(1600, 2400)
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(trackedApp(home: const Text('Home')));

      // Act

      // Assert
      final context = currentVisits().single.context!;
      expect(context.deviceClass, DeviceClass.tablet);
      expect(context.orientation, Orientation.portrait);
      expect(context.textScale, 1);
      expect(context.locale, isNotEmpty);
    },
  );
}
