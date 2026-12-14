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

import 'dart:ui';

import 'package:clock/clock.dart';
import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_app_analytika/src/recording/analytika_recording.dart';
import 'package:fiber_app_analytika/src/screen/navigation/shown_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meta/meta.dart';

import 'fake_clock.dart';
import 'recording_harness.dart';

/// The clock of the insight test running, which [wait] moves.
late FakeClock insightTime;

/// Runs [body] as a test on [insightTime], recording stopped at its end.
@isTest
void testInsight({required String description, required Future<void> Function() body}) {
  test(description, () async {
    insightTime = FakeClock(DateTime(2026, 11, 2, 10));
    try {
      await withClock(insightTime.clock, body);
    } finally {
      await withClock(insightTime.clock, stopRecordingForTest);
    }
  });
}

/// Starts recording in a session, as `Analytika.initialize()` does.
Future<void> launch() => startRecordingForTest();

/// Shows [screen] on top, closing the visit before it.
void show({required String screen}) => AnalytikaRecording.showScreen(
  screen: ShownScreen(name: ScreenName(screen), depth: 1),
  exit: ScreenExit.covered,
  arrival: ScreenArrival.push,
);

/// Lets [duration] go by on [insightTime].
void wait(Duration duration) => insightTime.advance(duration);

/// A frame of [milliseconds] whose raster ends [after] now.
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
