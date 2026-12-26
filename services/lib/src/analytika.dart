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

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_observable/fiber_observable.dart';
import 'package:fiber_services_analytika/src/analytika_state.dart';
import 'package:fiber_services_analytika/src/context/analytika_device_source.dart';
import 'package:fiber_services_analytika/src/error/analytika_exception.dart';
import 'package:fiber_services_analytika/src/error/analytika_exception_of.dart';
import 'package:fiber_services_analytika/src/family/book/breadcrumb_book.dart';
import 'package:fiber_services_analytika/src/family/book/event_book.dart';
import 'package:fiber_services_analytika/src/family/book/interaction_book.dart';
import 'package:fiber_services_analytika/src/family/book/report_book.dart';
import 'package:fiber_services_analytika/src/family/book/run_book.dart';
import 'package:fiber_services_analytika/src/family/book/screen_book.dart';
import 'package:fiber_services_analytika/src/family/book/session_book.dart';
import 'package:fiber_services_analytika/src/family/control/share_control.dart';
import 'package:fiber_services_analytika/src/options/analytika_options.dart';
import 'package:fiber_services_analytika/src/session/analytika_recorder.dart';
import 'package:fiber_services_analytika/src/share/analytika_sender.dart';
import 'package:fiber_services_analytika/src/store/analytika_store.dart';
import 'package:fiber_services_analytika/src/store/queries/analytika_queries.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sqlite3/common.dart';

/// The analytics of how the user uses the app, recorded and encrypted on
/// the device.
///
/// Use it to answer product questions from real use: which screens are
/// visited and for how long, where users give up a funnel, which taps go
/// nowhere, which screens are slow. Nothing leaves the device unless the
/// app sends it with [share].
///
/// [initialize] is the only call that turns the analytics on: from then
/// on, every launch, session, screen and tap is recorded, with no consent
/// to ask and nothing to configure. An app that does not want analytics,
/// for the GDPR or any other reason, removes that line, and nothing is
/// recorded:
///
/// ```dart
/// Future<void> main() async {
///   await Analytika.initialize();
///   runApp(const ShopApp());
/// }
/// ```
///
/// Each family of the analytics is an object of its own: [runs],
/// [sessions], [screens], [interactions] and [events] record and read what
/// they name, [reports] computes the indicators, funnels, journeys,
/// retention, exits, slow screens and adoption, [breadcrumbs] gives the
/// last moments to attach to an error, and [share] gives the JSON to a
/// developer or a server. Each read is an observable: its `value` is the
/// result now, and its `stream` gives it again as it changes.
///
/// ```dart
/// final paid = Analytika.events.name(const AnalytikaEventName('cart_paid')).count.value;
/// final indicators = Analytika.reports.indicators.value;
/// ```
///
/// What the user does on the screens is recorded by `fiber_app_analytika`:
/// its `AnalytikaRoot` and its
/// `AnalytikaNavigatorObserver` write the screens and the taps into the
/// sessions started here. Until [initialize] completes, they write
/// nothing.
///
/// The analytics never record what the user typed, the clipboard, a
/// screenshot, an advertising id, an id that survives a reinstall, the
/// location, the contacts or the installed apps, and everything they keep
/// is encrypted. A write never throws: one that fails is printed in the
/// console, so that the analytics never break the app. Every other call
/// throws only an [AnalytikaException].
final class Analytika {
  /// How many interactions and events written before [initialize] are
  /// kept, the oldest dropped past it.
  static const int pendingLimit = AnalytikaState.pendingLimit;
  static final ObservableBoolean _isInitialized = ObservableBoolean();
  static Future<void>? _initializing;
  static Future<void>? _closing;

  /// Whether the analytics are ready: `true` once [initialize] completed,
  /// `false` again from the start of [dispose], and `false` all along when
  /// [initialize] failed.
  ///
  /// A view or a service that reads the analytics only once they can be
  /// read follows it rather than polling:
  ///
  /// ```dart
  /// Analytika.isInitialized.value;                 // false
  /// await Analytika.initialize();
  /// Analytika.isInitialized.value;                 // true
  /// Analytika.isInitialized.stream.listen(render); // true, then false
  /// await Analytika.dispose();
  /// ```
  static final Observable<bool> isInitialized = _isInitialized.observable();

  /// The device [initialize] reads when it is given none.
  ///
  /// It is set by the code that starts the analytics, such as
  /// `fiber_services`, so that [initialize] needs no argument; tests reset
  /// it.
  ///
  /// ```dart
  /// Analytika.defaultDevice = DaemonAnalytikaDevice();
  /// await Analytika.initialize();
  /// Analytika.defaultDevice = const AnalytikaDeviceSource.none();
  /// ```
  static AnalytikaDeviceSource defaultDevice = const AnalytikaDeviceSource.none();

  const Analytika._();

  /// Starts the analytics and records from now on: the storage, which
  /// deletes everything dated older than [retentionDays], 30 at most, at
  /// each launch, the run of this launch, which reads the device from
  /// [device], and its first session.
  ///
  /// ```dart
  /// await Analytika.initialize();
  /// await Analytika.initialize(retentionDays: 14, sender: BackendSender());
  /// ```
  ///
  /// Nothing else is needed: the screens of an app wrapped in an
  /// `AnalytikaRoot` are recorded as soon as it completes. Removing the call turns the analytics off.
  ///
  /// The analytics read the device only through [device], so that they
  /// need no native code. Left out, it is the device set as the default,
  /// else a device that reports nothing.
  ///
  /// [sessionTimeout] is how long the app may stay in the background
  /// before its return starts a new session. [sender] is what
  /// `Analytika.share.send()` sends the analytics with, `null` to keep them
  /// on the device.
  ///
  /// What was written before it, up to [pendingLimit] interactions and
  /// events and the deepest scroll of the screen on top, is written to the
  /// first session, at the time it was captured.
  ///
  /// The time to the first frame of the app is measured from this call,
  /// so the earlier it runs, the closer it is.
  ///
  /// Calling it again while initialized does nothing. When it throws, a
  /// later call tries again. It throws only an [AnalytikaException], whose
  /// `code` is `AnalytikaErrorCode.invalidOptions` when [retentionDays] is
  /// below 1 (above 30, it is cut down to 30 with a warning) or [sessionTimeout] is not positive, before opening anything,
  /// `notEncrypted` when the app is built without the encryption of its
  /// database, `keyUnavailable` when the key store of the system refuses
  /// the key, `newerVersion` when the database was written by a newer
  /// version of the app, and `unavailable` otherwise, with the original
  /// error as its `cause`.
  ///
  /// A test starts the analytics with `startAnalytikaForTest` of
  /// `package:fiber_services_analytika/testing.dart` instead.
  static Future<void> initialize({
    AnalytikaDeviceSource? device,
    int retentionDays = AnalytikaOptions.defaultRetentionDays,
    Duration sessionTimeout = AnalytikaOptions.defaultSessionTimeout,
    AnalytikaSender? sender,
  }) => initializeWith(
    options: AnalytikaOptions(retentionDays: retentionDays, sessionTimeout: sessionTimeout),
    sender: sender,
    database: null,
    device: device ?? defaultDevice,
    keys: const DatabaseKeyStore.secure(),
  );

  /// [initialize] with [options] on the given [database], [device] and
  /// [keys], for `startAnalytikaForTest`. [database] and [keys] are ignored
  /// when another package opened the database first.
  @internal
  static Future<void> initializeWith({
    required AnalytikaOptions options,
    required AnalytikaSender? sender,
    required CommonDatabase? database,
    required AnalytikaDeviceSource device,
    required DatabaseKeyStore keys,
  }) {
    if (_initializing case final running?) return running;
    final launchClock = ActiveClock(true);
    WidgetsFlutterBinding.ensureInitialized();
    final closing = _closing;
    late final Future<void> initializing;
    initializing =
        _initializeAfter(
          closing: closing,
          options: options,
          sender: sender,
          database: database,
          device: device,
          keys: keys,
          launchClock: launchClock,
        ).onError<Object>(
          (error, stackTrace) => _forgetFailedInitialize(failed: initializing, error: error, stackTrace: stackTrace),
        );
    return _initializing = initializing;
  }

  /// The runs: one per launch, with the app, the device, its changes and
  /// totals kept up to date.
  static RunBook get runs => const RunBook.internal();

  /// The sessions: the current one, those kept, how the user came in, and
  /// their deletion.
  static SessionBook get sessions => const SessionBook.internal();

  /// The screens: the visit in progress, the visits of each session, what
  /// each screen and its sections add up to, and the performance of each
  /// screen.
  static ScreenBook get screens => const ScreenBook.internal();

  /// The interactions: the errors shown, the retries, the searches and the
  /// tabs the app records, and those of each session.
  static InteractionBook get interactions => const InteractionBook.internal();

  /// The custom events of the app, sent by the `@Analytics` groups of the
  /// services: its reads give them back by session, name, time or page.
  static EventBook get events => const EventBook.internal();

  /// What is computed from the analytics: the indicators, the funnels, the
  /// time to a first event, the journeys, the retention, the exits, the
  /// slow screens and the adoption.
  static ReportBook get reports => const ReportBook.internal();

  /// The breadcrumbs of the last moments: the last screens and taps, by
  /// name and time, to attach to an error.
  static BreadcrumbBook get breadcrumbs => const BreadcrumbBook.internal();

  /// The analytics as JSON for a developer, in a file, or sent to the
  /// server of the app.
  static ShareControl get share => const ShareControl.internal();

  /// Stops the analytics: the current session and run end, and every read
  /// stops updating. The database closes unless another package still
  /// uses it.
  ///
  /// What was kept in memory and not written yet is dropped, and the next
  /// [initialize] starts its first visit at the next change of screen.
  /// The recording of the screens is not stopped: call
  /// `AnalytikaApp.stop()` before this call, so
  /// that a tap made in between is not kept for the next [initialize].
  ///
  /// It may wait up to 3 seconds for the version of the app to be read.
  static Future<void> dispose() => _close((recorder) => recorder.dispose());

  /// Forgets the analytics as the system does when it kills the app:
  /// nothing is ended nor written. Used by `abandonAnalytikaForTest`.
  @internal
  static Future<void> abandon() => _close((recorder) => recorder.abandon());

  /// Closes the recorder that is open, or about to be, with [close], after
  /// the closing and the [initialize] in progress, so that an [initialize]
  /// called from now on starts once it completed.
  static Future<void> _close(Future<void> Function(AnalytikaRecorder recorder) close) {
    final initializing = _initializing;
    _initializing = null;
    final closing = _closeAfter(previous: _closing, initializing: initializing, close: close);
    _closing = closing;
    return closing.whenComplete(() {
      if (identical(_closing, closing)) {
        _closing = null;
      }
    });
  }

  /// Waits for the [previous] closing and the [initializing] in progress,
  /// then closes the recorder that was open with [close].
  static Future<void> _closeAfter({
    required Future<void>? previous,
    required Future<void>? initializing,
    required Future<void> Function(AnalytikaRecorder recorder) close,
  }) async {
    await previous;
    await initializing?.catchError((Object _) {});
    final recorder = AnalytikaState.dispose();
    _isInitialized.set(false);
    if (recorder != null) {
      await close(recorder);
    }
  }

  /// Waits for [closing], the closing in progress when [initialize] was
  /// called, then starts the analytics.
  static Future<void> _initializeAfter({
    required Future<void>? closing,
    required AnalytikaOptions options,
    required AnalytikaSender? sender,
    required CommonDatabase? database,
    required AnalytikaDeviceSource device,
    required DatabaseKeyStore keys,
    required ActiveClock launchClock,
  }) async {
    if (closing != null) {
      await closing.catchError((Object _) {});
    }
    await _initialize(
      options: options,
      sender: sender,
      database: database,
      device: device,
      keys: keys,
      launchClock: launchClock,
    );
  }

  static Future<void> _initialize({
    required AnalytikaOptions options,
    required AnalytikaSender? sender,
    required CommonDatabase? database,
    required AnalytikaDeviceSource device,
    required DatabaseKeyStore keys,
    required ActiveClock launchClock,
  }) async {
    options.check();
    final daos = AnalytikaDaos();
    try {
      await daos.initialize(database: database, keys: keys);
    } on Object catch (failure, failureStack) {
      throwAsAnalytikaException(error: failure, stackTrace: failureStack, action: 'be opened');
    }
    try {
      final store = AnalytikaStore(daos)..purge(now: clock.now().toUtc(), retention: options.retention);
      final recorder = AnalytikaRecorder(store: store, options: options, device: device, launchClock: launchClock);
      AnalytikaState.initialize(recorder: recorder, queries: AnalytikaQueries(daos), sender: sender);
      recorder.start();
      AnalytikaState.replayPending();
      AnalytikaLink.start();
      _isInitialized.set(true);
    } on Object catch (failure, failureStack) {
      AnalytikaState.forgetOpening();
      AnalytikaLink.dispose();
      await daos.dispose();
      throwAsAnalytikaException(error: failure, stackTrace: failureStack, action: 'be opened');
    }
  }

  /// Forgets [failed], an [initialize] that failed, unless a later call
  /// replaced it, so that a later call tries again, and throws its [error]
  /// again.
  static Never _forgetFailedInitialize({
    required Future<void> failed,
    required Object error,
    required StackTrace stackTrace,
  }) {
    if (identical(_initializing, failed)) {
      _initializing = null;
    }
    Error.throwWithStackTrace(error, stackTrace);
  }
}
