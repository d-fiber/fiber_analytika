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
import 'package:fiber_app_analytika/fiber_app_analytika.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meta/meta.dart';

import '../support/recorded.dart';
import '../support/recording_harness.dart';
import 'example_app.dart';

/// Runs [body] with the example on screen and its screens recording to a
/// database in memory, in a session unless [isSessionStarted] is `false`, as
/// before the services start one.
///
/// The recording starts and stops in the fake time of the test, so that
/// `tester.pump` moves its clocks.
@isTest
void testExample({
  required String description,
  required Future<void> Function(WidgetTester tester) body,
  bool isSessionStarted = true,
}) {
  testWidgets(description, (tester) async {
    await startRecordingForTest(isSessionStarted: isSessionStarted);
    AnalytikaApp.start();
    try {
      await tester.pumpWidget(AnalytikaRoot(child: ExampleApp()));
      await tester.pumpAndSettle();
      await body(tester);
    } finally {
      AnalytikaApp.stop();
      await stopRecordingForTest();
    }
  });
}

void main() {
  testExample(
    description: 'nothing is recorded before a session',
    body: (tester) async {
      // Arrange
      final increment = find.text('Increment');

      // Act
      await tester.tap(increment);
      await tester.pumpAndSettle();

      // Assert
      expect(recordedSessionCount(), 0);
      expect(rawRows('analytika_interactions'), isEmpty);
    },
    isSessionStarted: false,
  );

  testExample(
    description: 'a session started by the services opens the home screen',
    body: (tester) async {
      // Act
      startTestSession();
      await tester.pumpAndSettle();

      // Assert
      expect(recordedVisits().last.screen, const ScreenName('/'));
    },
    isSessionStarted: false,
  );

  testExample(
    description: 'incrementing records the tap on the tracked button',
    body: (tester) async {
      // Arrange
      final increment = find.text('Increment');

      // Act
      await tester.tap(increment);
      await tester.pumpAndSettle();

      // Assert
      final tap = recordedInteractions().whereType<TapInteraction>().single;
      expect(tap.target, const AnalytikaTarget(label: 'increment', source: TargetSource.id));
      expect(currentVisit().taps, 1);
    },
  );

  testExample(
    description: 'a visit of the details screen keeps its scroll',
    body: (tester) async {
      // Arrange
      await tester.tap(find.text('Open details'));
      await tester.pumpAndSettle();

      // Act
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Assert
      final visits = recordedVisits();
      final screens = visits.map((visit) => visit.screen).toList();
      expect(screens, const [ScreenName('/'), ScreenName('/details'), ScreenName('/')]);
      expect(visits[1].maxScrollPercent, greaterThan(0));
    },
  );

  testExample(
    description: 'tapping a row again and again is a rage tap',
    body: (tester) async {
      // Arrange
      await tester.tap(find.text('Open details'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      final row = find.text('Row 0');

      // Act
      for (var i = 0; i < 4; i++) {
        await tester.tap(row);
        await tester.pump(const Duration(milliseconds: 200));
      }

      // Assert
      expect(recordedInteractions().whereType<RageTapInteraction>(), hasLength(1));
    },
  );

  testExample(
    description: 'the sections seen on the details screen are recorded',
    body: (tester) async {
      // Arrange
      await tester.tap(find.text('Open details'));
      await tester.pumpAndSettle();

      // Act
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Assert
      final details = recordedVisits()[1];
      final intro = details.sections.singleWhere((section) => section.section == const SectionName('intro'));
      expect(intro.isSeen, isTrue);
      expect(details.sectionsSeen, greaterThanOrEqualTo(1));
    },
  );

  testExample(
    description: 'the path and the taps of the home screen are recorded',
    body: (tester) async {
      // Arrange
      await tester.tap(find.text('Increment'));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text('Open details'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Assert
      expect(recordedVisits().map((visit) => visit.screen.value), ['/', '/details', '/']);
      final home = recordingDaos.insights.heatmapCells(const ScreenName('/'));
      expect(home.fold(0, (taps, cell) => taps + cell.taps), 2);
      expect(home.fold(0, (dead, cell) => dead + cell.deadTaps), 0);
    },
  );

  testExample(
    description: 'the rows hold the tap and never a text of the screen',
    body: (tester) async {
      // Act
      await tester.tap(find.text('Increment'));
      await tester.pumpAndSettle();

      // Assert
      expect(recordingDaos.insights.featureTotals().single.name.value, 'increment');
      expect(everythingRecorded(), isNot(contains('Count')));
    },
  );
}
