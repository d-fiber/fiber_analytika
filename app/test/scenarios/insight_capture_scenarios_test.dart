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

import 'dart:async';

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_app_analytika/fiber_app_analytika.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/recorded.dart';
import '../support/recording_harness.dart';
import '../support/scenario_harness.dart';

const AnalytikaId _pay = AnalytikaId('pay');

final GlobalKey<NavigatorState> _navigator = GlobalKey();

/// A home screen with a tracked button at its center, and a details
/// screen named `/details` the test opens.
Widget _app() => MaterialApp(
  navigatorKey: _navigator,
  navigatorObservers: [AnalytikaNavigatorObserver()],
  routes: {'/details': (_) => const Scaffold(body: Text('Details'))},
  home: Scaffold(
    body: Center(
      child: Tracked(
        id: _pay,
        child: ElevatedButton(onPressed: () {}, child: const Text('Secret label 1234')),
      ),
    ),
  ),
);

void main() {
  testScenario(
    description:
        'a real tap lands in the heatmap, the adoption and the visits '
        'of its screen, and never its text',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      final home = currentVisit().screen;

      // Act
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      unawaited(_navigator.currentState!.pushNamed('/details'));
      await tester.pumpAndSettle();

      // Assert
      final cell = recordingDaos.insights.heatmapCells(home).single;
      expect(cell.cell, heatmapCellOf(x: 0.5, y: 0.5));
      expect(cell.taps, 1);
      final feature = recordingDaos.insights.featureTotals().single;
      expect(feature.name, FeatureName(_pay.name));
      expect(recordedVisits().map((visit) => visit.screen.value), ['/', '/details']);
      final tap = recordedInteractions().whereType<TapInteraction>().single;
      expect(tap.target.label, 'pay');
      expect(tap.screen, home);
      expect(everythingRecorded(), isNot(contains('Secret label')));
    },
  );

  testScenario(
    description: 'nothing of the insights is kept without a session',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      // Assert
      expect(recordingDaos.insights.featureTotals(), isEmpty);
      expect(recordingDaos.insights.heatmapScreens(), isEmpty);
      expect(rawRows('analytika_screen_visits'), isEmpty);
      expect(rawRows('analytika_interactions'), isEmpty);
    },
    isSessionStarted: false,
  );
}
