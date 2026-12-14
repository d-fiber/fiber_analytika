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
import 'package:fiber_app_analytika/src/recording/screen_state.dart';
import 'package:fiber_app_analytika/src/screen/navigation/shown_screen.dart';
import 'package:fiber_app_analytika/src/screen/visit/visit_recorder.dart';

/// What the capture writes through: the screen on top, the gestures and
/// what shows on the screen, turned into the visit on top and its rows in
/// the session the services record.
///
/// The services own the sessions; the screens are the
/// app's. The first call attaches the screens to `AnalytikaLink`, so that
/// each session of the services opens the visit of the screen on top and
/// closes it, while the app writes the visit, its taps and its scrolls
/// through the `ScreenRecords` the services handed it. The app never opens
/// the database nor reads what it wrote.
///
/// An app never calls it: the observer, the widgets and the capture of
/// this package do. Before the services start, an interaction and the
/// deepest scroll are kept in memory and written once they ran, and the
/// other calls do nothing. Nothing is written while no session is
/// recorded, as when the services never called `Analytika.initialize()`.
///
/// ```dart
/// AnalytikaRecording.showScreen(
///   screen: const ShownScreen(name: ScreenName('/cart'), depth: 2),
///   exit: ScreenExit.covered,
///   arrival: ScreenArrival.push,
/// );
/// AnalytikaRecording.record(
///   const InteractionDraft(
///     kind: InteractionKind.tap,
///     target: AnalytikaTarget(label: 'pay', source: TargetSource.tracked),
///   ),
/// );
/// ```
// The app has one analytics, recorded from anywhere, so its members are
// static.
// ignore: avoid_classes_with_only_static_members
abstract final class AnalytikaRecording {
  /// The screen on top, as the last [showScreen] gave it, `null` before
  /// one and once the services stop.
  static ShownScreen? get screen {
    ScreenState.attach();
    return ScreenState.screen;
  }

  /// Whether a visit is recorded and its screen is visible, in the
  /// foreground with no dialog over it, so that a measure of its sections
  /// counts.
  static bool get isScreenVisible {
    ScreenState.attach();
    return ScreenState.live?.isScreenVisible ?? false;
  }

  /// Whether the visits of screens are recorded, `true` until the capture
  /// stops its screens.
  ///
  /// While it is `false`, the visit on top ends at the next [showScreen]
  /// and no new visit starts; once it is `true` again, the screen on top
  /// starts a visit.
  static bool get isRecordingScreens => ScreenState.isRecordingScreens;

  static set isRecordingScreens(bool value) {
    ScreenState.attach();
    ScreenState.isRecordingScreens = value;
  }

  /// Whether the frames drawn during the visit on top are counted, `true`
  /// until the capture stops its frames.
  static bool get isRecordingFrames => ScreenState.isRecordingFrames;

  static set isRecordingFrames(bool value) {
    ScreenState.attach();
    ScreenState.isRecordingFrames = value;
  }

  /// Ends the visit on top as [exit] and starts the visit of [screen],
  /// arrived by [arrival], or no visit when [screen] is `null`.
  static void showScreen({required ShownScreen? screen, required ScreenExit exit, required ScreenArrival arrival}) {
    ScreenState.attach();
    ScreenState.showScreen(screen: screen, exit: exit, arrival: arrival);
  }

  /// Writes [draft] to the current session and the visit on top, with the
  /// counter of the visit and the insights it moves in one transaction.
  static void record(InteractionDraft draft) {
    ScreenState.attach();
    ScreenState.record(draft);
  }

  /// Counts a dialog, a sheet or a menu opened over the visit on top,
  /// which stops counting its visible time.
  static void overlayOpened() => _live?.overlayOpened();

  /// Counts a dialog, a sheet or a menu over the visit on top that closed.
  static void overlayClosed() => _live?.overlayClosed();

  /// Keeps the first interaction of the visit on top, a tap or a scroll
  /// by the user, unless it had one.
  static void interacted() => _live?.interacted();

  /// Counts a text field of the visit on top that got the focus.
  static void fieldFocused() => _live?.fieldFocused();

  /// Counts the keyboard of the system coming up on the visit on top.
  static void keyboardShown() => _live?.keyboardShown();

  /// Counts a snack bar shown on the visit on top.
  static void snackBarShown() => _live?.snackBarShown();

  /// Counts an error appearing under a text field of the visit on top.
  static void fieldErrorShown() => _live?.fieldErrorShown();

  /// Keeps [percent], from 0 to 100, as the scroll of the screen on top
  /// when it is deeper than the one kept, written at the end of the frame.
  static void scrolled(int percent) {
    ScreenState.attach();
    ScreenState.scrolled(percent);
  }

  /// Keeps [percent], from 0 to 100, as the depth of [scrollable] of the
  /// visit on top, and as its scroll when [isVertical], when it is deeper.
  static void scrolledIn({required ScrollableName scrollable, required int percent, required bool isVertical}) =>
      _live?.scrolledIn(scrollable: scrollable, percent: percent, isVertical: isVertical);

  /// Takes [visible] as the sections of the visit on top that show enough
  /// now, writing those seen long enough as [options] says, and returns
  /// how long until the next one can become seen, `null` when none can.
  static Duration? measureSections({required Set<SectionName> visible, required SectionOptions options}) =>
      _live?.measureSections(visible: visible, options: options);

  static VisitRecorder? get _live {
    ScreenState.attach();
    return ScreenState.live;
  }
}
