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
import 'package:fiber_services_analytika/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meta/meta.dart';
import 'package:sqlite3/sqlite3.dart';

import 'shown_app.dart';

/// Runs [body] as a widget test with the analytics recording to a database
/// in memory, reading nothing from the device.
///
/// The analytics are initialized and disposed in the fake time of the
/// test, so that `tester.pump` moves their clocks.
@isTest
void testAnalytika({
  required String description,
  required Future<void> Function(WidgetTester tester) body,
  AnalytikaOptions options = const AnalytikaOptions(),
}) {
  testWidgets(description, (tester) async {
    await startAnalytikaForTest(options: options, database: sqlite3.openInMemory());
    try {
      await body(tester);
    } finally {
      await Analytika.dispose();
    }
  });
}

/// The current session.
SessionId currentSession() => Analytika.sessions.currentId ?? (throw StateError('No session.'));

/// The interactions of the current session.
List<AnalytikaInteraction> currentInteractions() => Analytika.interactions.ofSession(currentSession()).value;

/// The visits of the current session.
List<ScreenVisit> currentVisits() => Analytika.screens.visits(currentSession()).value;

/// [home] in an app whose home screen `/` is shown to the analytics as
/// the observer of the capture would show it.
Widget trackedApp({required Widget home}) => shownApp(home);
