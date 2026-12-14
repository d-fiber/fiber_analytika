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
import 'package:fiber_app_analytika/src/capture/tap/rage_tap_options.dart';
import 'package:fiber_app_analytika/src/recording/analytika_recording.dart';
import 'package:fiber_app_analytika/src/screen/navigation/screen_describer.dart';
import 'package:fiber_app_analytika/src/screen/navigation/shown_screen.dart';
import 'package:fiber_app_analytika/src/screen/section/scan_requests.dart';
import 'package:fiber_observable/fiber_observable.dart';
import 'package:meta/meta.dart';

/// What the app side holds while the app runs: whether it records, how
/// the screens are named, and what asks the `AnalytikaRoot` for a new
/// measure.
///
/// `AnalytikaApp` changes it; the observer, the widgets and the pointers
/// read it, so that none of them imports `AnalytikaApp` back. What they
/// see goes to `AnalytikaRecording`, which writes it.
@internal
// The app has one recording, so its members are static.
// ignore: avoid_classes_with_only_static_members
abstract final class AnalytikaAppState {
  /// When a section counts as seen, and how often the `AnalytikaRoot`
  /// measures the screen.
  static const SectionOptions sections = SectionOptions();

  /// When a burst of taps counts as rage taps, read at each start: the
  /// default rule, which only a test of the bursts changes.
  static RageTapOptions rageTaps = const RageTapOptions();

  /// Whether the app records, set by the runner that starts and stops it,
  /// and handed out read only by `AnalytikaApp.isRunning`.
  static final ObservableBoolean isRunning = ObservableBoolean();

  /// What tells the screen of a route from its settings, as
  /// `AnalytikaApp.describer` set it.
  static ScreenDescriber? describer;

  /// What asks the `AnalytikaRoot` in the tree for a new measure.
  static final ScanRequests scans = ScanRequests();

  /// Ends the visit on top as [exit] and starts the visit of [screen], as
  /// an `AnalytikaNavigatorObserver` saw it, and asks for a measure of the
  /// new screen.
  static void showScreen({required ShownScreen? screen, required ScreenExit exit, required ScreenArrival arrival}) {
    AnalytikaRecording.showScreen(screen: screen, exit: exit, arrival: arrival);
    scans.request();
  }

  /// Tells the visit on top that a dialog, a sheet or a menu over it
  /// closed, and asks for a measure of the screen it uncovers.
  static void overlayClosed() {
    AnalytikaRecording.overlayClosed();
    scans.request();
  }

  /// Tells the visit on top that the user tapped or scrolled, and asks for
  /// a measure of the screen that may have changed.
  static void interacted() {
    AnalytikaRecording.interacted();
    scans.request();
  }

  /// Tells the visit on top that a text field got the focus, and asks for
  /// a measure of the screen the keyboard may cover.
  static void fieldFocused() {
    AnalytikaRecording.fieldFocused();
    scans.request();
  }

  /// Takes [visible] as the sections of the visit on top that show enough
  /// now, and returns how long until the next one can become seen.
  static Duration? measureSections(Set<SectionName> visible) =>
      AnalytikaRecording.measureSections(visible: visible, options: sections);
}
