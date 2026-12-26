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
import 'package:fiber_app_analytika/src/recording/analytika_recording.dart';
import 'package:fiber_app_analytika/src/recording/screen_state.dart';
import 'package:fiber_app_analytika/src/screen/navigation/shown_screen.dart';
import 'package:fiber_app_analytika/src/screen/visit/visit_recorder.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/recorded.dart';
import '../../../support/scenario_harness.dart';

void main() {
  VisitRecorder visits() => ScreenState.live ?? (throw StateError('The screens are not open.'));

  void show(String screen) => AnalytikaRecording.showScreen(
    screen: ShownScreen(name: ScreenName(screen), depth: 1),
    exit: ScreenExit.covered,
    arrival: ScreenArrival.push,
  );

  testScenario(
    description: 'a screen shown in a session opens a visible visit',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(const SizedBox());

      // Act
      show('/home');

      // Assert
      expect(visits().visitId, isNotNull);
      expect(visits().isScreenVisible, isTrue);
    },
  );

  testScenario(
    description: 'a dialog over the screen hides it until the dialog closes',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(const SizedBox());
      show('/home');

      // Act
      AnalytikaRecording.overlayOpened();
      final isVisibleUnderDialog = visits().isScreenVisible;
      AnalytikaRecording.overlayClosed();

      // Assert
      expect(isVisibleUnderDialog, isFalse);
      expect(visits().isScreenVisible, isTrue);
    },
  );

  testScenario(
    description: 'a screen shown without a session opens no visit',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(const SizedBox());

      // Act
      show('/home');

      // Assert
      expect(visits().visitId, isNull);
    },
    isSessionStarted: false,
  );

  testScenario(
    description: 'the next screen closes the visit before it opens its own',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(const SizedBox());
      show('/home');
      final first = visits().visitId;

      // Act
      show('/details');

      // Assert
      expect(visits().visitId, isNot(first));
      final screens = recordedVisits().map((visit) => visit.screen.value).toList();
      expect(screens, ['/home', '/details']);
    },
  );
}
