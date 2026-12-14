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

import 'package:fiber_analytika/recording.dart';
import 'package:fiber_app_analytika/src/app_state.dart';
import 'package:fiber_app_analytika/src/capture/pointer_capture.dart';
import 'package:fiber_app_analytika/src/recording/analytika_recording.dart';
import 'package:meta/meta.dart';

/// Starts and stops the recording of the app, and keeps the
/// [PointerCapture] that listens to the pointers and the focus while it
/// runs.
@internal
// The app has one recording, so its members are static.
// ignore: avoid_classes_with_only_static_members
abstract final class CaptureRunner {
  static PointerCapture? _capture;

  /// Starts recording everything. Does nothing while it runs.
  static void start() {
    if (AnalytikaAppState.isRunning.value) return;
    _run(true);
  }

  /// Stops recording, writing the text field that has the focus. Does
  /// nothing while it is stopped.
  static void stop() {
    if (!AnalytikaAppState.isRunning.value) return;
    _run(false);
  }

  /// How the last gesture the pointers saw closed an overlay.
  static OverlayDismissal dismissal() => _capture?.dismissal() ?? OverlayDismissal.other;

  static void _run(bool isRunning) {
    AnalytikaAppState.isRunning.value = isRunning;
    if (isRunning) {
      (_capture ??= PointerCapture(AnalytikaAppState.rageTaps)).start();
    } else {
      _capture?.stop();
      _capture = null;
    }
    AnalytikaRecording.isRecordingScreens = isRunning;
    AnalytikaRecording.isRecordingFrames = isRunning;
  }
}
