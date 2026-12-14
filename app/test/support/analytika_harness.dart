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
import 'package:fiber_app_analytika/src/app_state.dart';
import 'package:fiber_app_analytika/src/capture/tap/rage_tap_options.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meta/meta.dart';

import 'recorded.dart';
import 'recording_harness.dart';

/// Runs [body] as a widget test with the screens recording to a database
/// in memory, in a session unless [isSessionStarted] is `false`, as before the
/// services start one.
///
/// The recording starts and stops in the fake time of the test, so that
/// `tester.pump` moves its clocks. `AnalytikaApp` starts with it, finding
/// the rage taps as [rageTaps] says, the default ones when it is `null`,
/// and stops before it stops.
@isTest
void testAnalytika({
  required String description,
  required Future<void> Function(WidgetTester tester) body,
  bool isSessionStarted = true,
  RageTapOptions? rageTaps,
}) {
  testWidgets(description, (tester) async {
    await startRecordingForTest(isSessionStarted: isSessionStarted);
    AnalytikaAppState.rageTaps = rageTaps ?? const RageTapOptions();
    AnalytikaApp.start();
    try {
      await body(tester);
    } finally {
      AnalytikaApp.stop();
      AnalytikaAppState.rageTaps = const RageTapOptions();
      await stopRecordingForTest();
    }
  });
}

/// The interactions of the session being recorded, in their order.
List<AnalytikaInteraction> currentInteractions() => recordedInteractions();

/// The visits of the session being recorded, in their order.
List<ScreenVisit> currentVisits() => recordedVisits();

/// [home] in an app with an `AnalytikaRoot` at its top and an observer on
/// its navigator, built with [routes] and [onGenerateRoute].
Widget trackedApp({Widget? home, Map<String, WidgetBuilder> routes = const {}, RouteFactory? onGenerateRoute}) =>
    AnalytikaRoot(
      child: MaterialApp(
        home: home,
        routes: routes,
        onGenerateRoute: onGenerateRoute,
        navigatorObservers: [AnalytikaNavigatorObserver()],
      ),
    );

/// The session being recorded.
SessionId currentSessionId() => currentSession();
