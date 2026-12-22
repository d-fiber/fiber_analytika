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
import 'dart:ui';

import 'package:clock/clock.dart';
import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:fiber_services_analytika/src/analytika_state.dart';
import 'package:fiber_services_analytika/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import 'fake_clock.dart';
import 'restart_session.dart';
import 'seed_screens.dart';

/// The clock of the insight test running, which starts on a Monday at 10.
late FakeClock insightTime;

/// The path of the database of the insight test running, kept on the disk
/// so that a test can launch the app again on it.
late String insightPath;

/// The raw database of the launch running, to look at its rows and plans.
late Database insightDatabase;

/// Runs [body] as a test whose analytics record to a file, on a clock the
/// test moves, the whole test inside that clock.
@isTest
void testInsight({required String description, required Future<void> Function() body}) {
  test(description, () async {
    final folder = Directory.systemTemp.createTempSync('analytika_insight');
    insightPath = p.join(folder.path, 'app.sqlite');
    insightTime = FakeClock(DateTime(2026, 11, 2, 10));
    try {
      await withClock(insightTime.clock, body);
    } finally {
      await withClock(insightTime.clock, Analytika.dispose);
      folder.deleteSync(recursive: true);
    }
  });
}

/// Starts the analytics on the database of the test, with [options].
Future<void> launch({AnalytikaOptions options = const AnalytikaOptions()}) async {
  insightDatabase = sqlite3.open(insightPath);
  await startAnalytikaForTest(options: options, database: insightDatabase);
}

/// Ends the analytics as the app does on a close, then starts them again
/// with [options].
Future<void> relaunch({AnalytikaOptions options = const AnalytikaOptions()}) async {
  await Analytika.dispose();
  await launch(options: options);
}

/// Stops the analytics as the system kills the app, in the foreground
/// unless [isInBackground], then starts them again.
Future<void> killAndRelaunch({bool isInBackground = false}) async {
  if (isInBackground) {
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  }
  await abandonAnalytikaForTest();
  TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await launch();
}

/// Ends the current session on the screen on top and starts a new one
/// with no screen, unless [isScreenKept], which starts it on that screen.
void newSession({bool isScreenKept = false}) {
  endSession();
  if (!isScreenKept) {
    seedScreen(screen: null, exit: ScreenExit.sessionEnd);
  }
  startSession();
}

/// Shows [screen] on top, the screen before it ending as [exit].
void show({required String screen, ScreenExit exit = ScreenExit.covered, ScreenArrival arrival = ScreenArrival.push}) =>
    seedScreen(screen: ScreenName(screen), exit: exit, arrival: arrival);

/// Goes back from the screen on top to [screen].
void back(String screen) => show(screen: screen, exit: ScreenExit.back, arrival: ScreenArrival.back);

/// Shows each screen of [screens] in a row.
void walk(List<String> screens) {
  for (final screen in screens) {
    show(screen: screen);
  }
}

/// Records a tap of [kind] at [x], [y] on [target].
void tap({
  double x = 0.5,
  double y = 0.5,
  InteractionKind kind = InteractionKind.tap,
  AnalytikaTarget target = const AnalytikaTarget(label: 'Button', source: TargetSource.type),
  int? amount,
}) => AnalytikaState.record(InteractionDraft(kind: kind, target: target, x: x, y: y, amount: amount));

/// Moves the clock of the test [duration] forward.
void wait(Duration duration) => insightTime.advance(duration);

/// A frame of [milliseconds] that ended [after] the time now, on the wall
/// clock the stable render reads.
FrameTiming frameEndingIn({required Duration after, int milliseconds = 8}) {
  final end = clock.now().toUtc().add(after).microsecondsSinceEpoch;
  final span = milliseconds * 1000;
  return FrameTiming(
    vsyncStart: 0,
    buildStart: 0,
    buildFinish: span ~/ 2,
    rasterStart: span ~/ 2,
    rasterFinish: span,
    rasterFinishWallTime: end,
  );
}

/// The id of the session being recorded.
SessionId currentId() => Analytika.sessions.currentId ?? (throw StateError('No session.'));

/// The steps of the plan SQLite chooses for [sql], joined.
String planOf(String sql) =>
    [for (final row in insightDatabase.select('EXPLAIN QUERY PLAN $sql')) row['detail'] as String].join(' | ');
