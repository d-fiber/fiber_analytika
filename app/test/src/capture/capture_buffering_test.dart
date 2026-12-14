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

import 'package:fiber_app_analytika/fiber_app_analytika.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/recorded.dart';
import '../../support/recording_harness.dart';

Widget _app() => MaterialApp(
  navigatorObservers: [AnalytikaNavigatorObserver()],
  home: Center(
    child: Tracked(
      id: const AnalytikaId('pay'),
      child: FilledButton(onPressed: () {}, child: const Text('Pay')),
    ),
  ),
);

void main() {
  testWidgets('a tap captured before the database opens is written once the '
      'session of the services starts', (tester) async {
    // Arrange
    AnalytikaApp.start();
    await tester.pumpWidget(_app());
    await tester.tap(find.text('Pay'));

    // Act
    await startRecordingForTest();

    // Assert
    final tap = recordedInteractions().whereType<TapInteraction>().single;
    expect(tap.target.label, 'pay');
    expect(tap.screen, const ScreenName('/'));
    AnalytikaApp.stop();
    await stopRecordingForTest();
  });

  testWidgets('a tap captured before the database opens is dropped while '
      'no session is recorded', (tester) async {
    // Arrange
    AnalytikaApp.start();
    await tester.pumpWidget(_app());
    await tester.tap(find.text('Pay'));
    await startRecordingForTest(isSessionStarted: false);

    // Act
    startTestSession();

    // Assert
    expect(recordedInteractions().whereType<TapInteraction>(), isEmpty);
    AnalytikaApp.stop();
    await stopRecordingForTest();
  });
}
