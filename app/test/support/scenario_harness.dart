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
import 'package:fiber_app_analytika/src/app_state.dart';
import 'package:fiber_app_analytika/src/capture/tap/rage_tap_options.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meta/meta.dart';

import 'recorded.dart';
import 'recording_harness.dart';

/// Runs [body] as a widget test with the screens recording to a database
/// in memory, in a session unless [isSessionStarted] is `false`, and `AnalytikaApp`
/// finding the rage taps as [rageTaps] says, or stopped when [isCapturing] is
/// `false`.
///
/// The recording starts and stops in the fake time of the test, so that
/// `tester.pump` moves its clocks.
@isTest
void testScenario({
  required String description,
  required Future<void> Function(WidgetTester tester) body,
  bool isSessionStarted = true,
  RageTapOptions rageTaps = const RageTapOptions(),
  bool isCapturing = true,
}) {
  testWidgets(description, (tester) async {
    await startRecordingForTest(isSessionStarted: isSessionStarted);
    AnalytikaAppState.rageTaps = rageTaps;
    if (isCapturing) {
      AnalytikaApp.start();
    }
    try {
      await body(tester);
    } finally {
      AnalytikaApp.stop();
      AnalytikaAppState.rageTaps = const RageTapOptions();
      await stopRecordingForTest();
    }
  });
}

/// The interactions of the latest session, in their order.
List<AnalytikaInteraction> latestInteractions() => recordedInteractions(latestSession());

/// The taps of the latest session.
List<TapInteraction> latestTaps() => latestInteractions().whereType<TapInteraction>().toList();

/// The rage taps of the latest session.
List<RageTapInteraction> latestRageTaps() => latestInteractions().whereType<RageTapInteraction>().toList();

/// The visits of the latest session.
List<ScreenVisit> latestVisits() => recordedVisits(latestSession());

/// [home] in an app whose navigator is followed by the analytics.
Widget scenarioApp(Widget home) => MaterialApp(home: home, navigatorObservers: [AnalytikaNavigatorObserver()]);

/// Takes the app to the background, as the system does.
void goToBackground(WidgetTester tester) => tester.binding
  ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
  ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
  ..handleAppLifecycleStateChanged(AppLifecycleState.paused);

/// Brings the app back to the foreground, as the system does.
void comeBack(WidgetTester tester) => tester.binding
  ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
  ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
  ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);

/// Taps at [position], then lets [after] go by.
Future<void> tapAndWait({
  required WidgetTester tester,
  required Offset position,
  Duration after = Duration.zero,
}) async {
  await tester.tapAt(position);
  await tester.pump(after);
}
