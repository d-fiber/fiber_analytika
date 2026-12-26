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

import 'package:fiber_analytika/src/link/analytika_screen_port.dart';
import 'package:fiber_analytika/src/link/live_session.dart';
import 'package:fiber_analytika/src/link/screen_records.dart';
import 'package:fiber_analytika/src/model/screen_arrival.dart';
import 'package:fiber_analytika/src/model/screen_exit.dart';
import 'package:fiber_analytika/src/stored/interaction_draft.dart';
import 'package:fiber_analytika/src/stored/visit_id.dart';
import 'package:fiber_analytika/src/time/monotonic_clock.dart';
import 'package:fiber_observable/fiber_observable.dart';

/// Where the sessions of the services and the screens of the app meet,
/// without either depending on the other.
///
/// The services own the sessions: they set up the database, hand the app
/// the [records] it may write with, and start, end or drop each
/// [session]. The app owns the screens: it [attach]es its
/// [AnalytikaScreenPort], which opens the visit of the screen on top in
/// the session, writes its taps and scrolls, and closes it. A read of the
/// services asks for [visitId] and [flush]es first, so it sees the visit on
/// top as it is now.
///
/// An app never calls it: `fiber_services_analytika` and
/// `fiber_app_analytika` do.
///
/// ```dart
/// // The services, once the database is set up.
/// AnalytikaLink.initialize(records: records, time: time, isForeground: true);
/// AnalytikaLink.isInitialized.value; // true
/// AnalytikaLink.startSession(
///   session: session,
///   arrival: ScreenArrival.push,
///   now: time.now(),
/// );
///
/// // The app, once its capture starts.
/// AnalytikaLink.attach(screens);
/// ```
final class AnalytikaLink {
  /// How many captures each side keeps before it can write them, the
  /// oldest dropped past it.
  static const int pendingLimit = 500;
  static AnalytikaScreenPort? _screens;
  static ScreenRecords? _records;
  static MonotonicClock? _time;
  static LiveSession? _session;
  static bool _isForeground = true;
  static bool _isStarted = false;
  static final ObservableBoolean _isInitialized = ObservableBoolean();

  const AnalytikaLink._();

  /// What the screens write with, `null` until the services initialize
  /// it.
  static ScreenRecords? get records => _records;

  /// The clock both sides time their rows with, `null` until the services
  /// initialize it.
  static MonotonicClock? get time => _time;

  /// The session being recorded, `null` while none is.
  static LiveSession? get session => _session;

  /// Whether the app is in the foreground, as the services last saw it.
  static bool get isForeground => _isForeground;

  /// `false` until the services [initialize] it, `false` again after
  /// [dispose].
  ///
  /// ```dart
  /// AnalytikaLink.isInitialized.stream.listen((isInitialized) {});
  /// ```
  static Observable<bool> get isInitialized => _isInitialized.observable();

  /// Whether the services finished starting.
  static bool get isStarted => _isStarted;

  /// The visit on top, `null` while none is recorded or no screens are
  /// attached.
  static VisitId? get visitId => _screens?.visitId;

  /// Attaches the [screens] of the app, which hear at once what the
  /// services already initialized and started.
  static void attach(AnalytikaScreenPort screens) {
    if (identical(_screens, screens)) return;
    _screens = screens;
    final time = _time;
    if (_records == null || time == null) return;
    screens.opened();
    if (_session != null) {
      screens.sessionStarted(arrival: ScreenArrival.push, now: time.now());
    }
    if (_isStarted) {
      screens.started();
    }
  }

  /// Detaches [screens], which hear nothing more.
  static void detach(AnalytikaScreenPort screens) {
    if (identical(_screens, screens)) {
      _screens = null;
    }
  }

  /// The services set up the database: the screens write with [records]
  /// and time their rows with [time].
  ///
  /// A second call replaces [records], [time] and [isForeground].
  static void initialize({required ScreenRecords records, required MonotonicClock time, required bool isForeground}) {
    _records = records;
    _time = time;
    _isForeground = isForeground;
    _isInitialized.set(true);
    _screens?.opened();
  }

  /// The services finished starting.
  static void start() {
    _isStarted = true;
    _screens?.started();
  }

  /// [session] starts, arrived by [arrival] at [now].
  static void startSession({required LiveSession session, required ScreenArrival arrival, required DateTime now}) {
    _session = session;
    _screens?.sessionStarted(arrival: arrival, now: now);
  }

  /// The session ends at [at], its visit on top closing as [exit].
  static void endSession({required ScreenExit exit, required DateTime at}) {
    if (_session == null) return;
    _screens?.sessionEnded(exit: exit, at: at);
    _session = null;
  }

  /// The app went to the foreground, or left it.
  static void foreground(bool isForeground) {
    _isForeground = isForeground;
    _screens?.foreground(isForeground);
  }

  /// Writes what the visit on top counted so far, telling the reads only
  /// when [isNotifying] is `true`.
  static void flush({bool isNotifying = false}) => _screens?.flush(isNotifying);

  /// Writes [draft], made at [at], through the screens, and returns
  /// whether they took it; without screens the services write it alone.
  static bool interaction({required InteractionDraft draft, required DateTime at}) {
    final screens = _screens;
    if (screens == null) return false;
    screens.interaction(draft: draft, at: at);
    return true;
  }

  /// The services stop: only the end of the session may still be written.
  static void stop() {
    _isStarted = false;
    _screens?.stopping();
  }

  /// The services released the database; [initialize] may set it up
  /// again.
  static void dispose() {
    _screens?.closed();
    _isInitialized.set(false);
    _records = null;
    _time = null;
    _session = null;
    _isStarted = false;
    _isForeground = true;
  }
}
