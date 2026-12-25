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

import 'package:fiber_app_analytika/src/app_state.dart';
import 'package:fiber_app_analytika/src/capture/capture_runner.dart';
import 'package:fiber_app_analytika/src/privacy/personal_data.dart';
import 'package:fiber_app_analytika/src/screen/navigation/screen_describer.dart';
import 'package:fiber_observable/fiber_observable.dart';

/// The app side of the analytics: what the user does on the screens,
/// turned into the rows `Analytika` keeps.
///
/// There is nothing to set up and nothing to configure. The
/// `AnalytikaRoot` the app is wrapped in starts it and follows the screen on
/// top, and each navigator reports its screens through an
/// `AnalytikaNavigatorObserver`. From then on, every screen gives all it
/// can: its visits and the dialogs and sheets over them, the frames drawn
/// during each visit, its sections, how far it scrolled, the taps, long
/// presses, double taps, rage taps and dead taps, the time spent in text
/// fields, the snack bars and the errors under the fields.
///
/// It records only once the services called `Analytika.initialize()`.
/// Without that call, as in an app that turned the analytics off, the
/// widgets and the observer stay silent: nothing is written and nothing
/// fails.
///
/// An app starts it with [start], or lets its `AnalytikaRoot` start it:
///
/// ```dart
/// runApp(
///   AnalytikaRoot(
///     child: MaterialApp(navigatorObservers: [AnalytikaNavigatorObserver()]),
///   ),
/// );
/// ```
///
/// A tap is named after the nearest `Tracked` above the widget hit, else
/// the value of a `ValueKey`, else a `Semantics` label, else the type of
/// the widget. Its position is kept relative to its view, from 0 to 1 on
/// each axis, never in pixels. A tap counts as dead when nothing above the
/// widget hit reacts to a tap: no `GestureDetector`, `InkWell`, button,
/// text field or slider. What is typed in a text field is never read: only
/// the time it kept the focus. The scroll is the one of the vertical list
/// the user last touched or scrolled with a wheel. Nothing inside an
/// `AnalytikaIgnore` is recorded. The names of the screens, the labels of
/// the taps and the names of the sections are read after decoding their
/// percent encodings, and an email address, a phone number or a long
/// token in them is replaced by `<redacted>`: a parameter of a screen that
/// holds one is left out. [isRedactingPersonalData] turns it off.
///
/// It only observes the pointers, so the app behaves the same.
final class AnalytikaApp {
  const AnalytikaApp._();

  static final Observable<bool> _isRunning = AnalytikaAppState.isRunning.observable();

  /// Whether the app records what the user does, `true` from [start] on.
  ///
  /// It can be read before `Analytika.initialize()`, and its stream keeps
  /// going after `Analytika.dispose()`.
  static Observable<bool> get isRunning => _isRunning;

  /// What tells the screen each route shows, `null` to name the screens by
  /// `RouteSettings.name`.
  ///
  /// Without one, a route of an `AppRouter` is named by its location, such
  /// as `/store/12`, so that `/store/12` and `/store/40` count as two
  /// screens. A describer that reads the pattern of the route counts them
  /// as one, `/store/:storeId`, with the store as a parameter. The screens
  /// shown from then on use it. The parameters it gives are the only ones
  /// recorded, so it leaves out what must not be, such as the id of a
  /// person.
  static ScreenDescriber? get describer => AnalytikaAppState.describer;

  static set describer(ScreenDescriber? describer) => AnalytikaAppState.describer = describer;

  /// Whether personal data is redacted from what the app side records,
  /// `true` by default.
  ///
  /// The names of the screens, from the describer or the route, the
  /// labels of the taps and fields, and the names of the sections are
  /// read after decoding their percent encodings, so that `%40` is an `@`.
  /// An email address, a phone number of 7 digits or more, or a token of
  /// 20 characters or more holding digits, such as an id or a UUID, is
  /// replaced by `<redacted>`, and the query and fragment of a route name
  /// are dropped. A parameter of a screen that holds one is left out.
  ///
  /// An app whose names and labels hold no personal data, and that wants
  /// them as they are, turns it off in `main`, before `runApp`:
  ///
  /// ```dart
  /// AnalytikaApp.isRedactingPersonalData = false;
  /// ```
  static bool get isRedactingPersonalData => PersonalData.isRedacting;

  static set isRedactingPersonalData(bool isRedacting) => PersonalData.isRedacting = isRedacting;

  /// Starts recording what the user does. Does nothing while it runs.
  ///
  /// The first `AnalytikaRoot` calls it, so an app wrapped in one never
  /// does. It can start before `Analytika.initialize()`:
  /// what it sees before is kept in memory, up to `Analytika.pendingLimit`
  /// interactions, and written once the analytics start.
  static void start() => CaptureRunner.start();

  /// Stops recording what the user does, writing the text field that has
  /// the focus. Does nothing while it is stopped.
  ///
  /// A test calls it at the end, and an app calls it before
  /// `Analytika.dispose()`, so
  /// that a tap made in between is not kept for the next
  /// `Analytika.initialize()`. What was recorded stays.
  static void stop() => CaptureRunner.stop();
}
