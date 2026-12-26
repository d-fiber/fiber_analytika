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

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_services_analytika/src/context/analytika_device_source.dart';
import 'package:fiber_services_analytika/src/context/context_tracker.dart';
import 'package:fiber_services_analytika/src/model/usage/retention_day.dart';
import 'package:fiber_services_analytika/src/options/analytika_options.dart';
import 'package:fiber_services_analytika/src/run/run_recorder.dart';
import 'package:fiber_services_analytika/src/store/analytika_store.dart';
import 'package:fiber_services_analytika/src/time/calendar_days.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The analytics while they run: the run and the session being recorded,
/// and every write of the services to the store.
///
/// It follows the state of the app, so that the time in the background is
/// never counted and a long background starts a new session. It records
/// from [start] on, with no other call.
///
/// The run of the launch is recorded by [runs]; this recorder owns the
/// session, and writes its events. The visits of the screens are the
/// app's: it hands each session to them through `AnalytikaLink`, which
/// opens, counts and closes the visit on top.
@internal
final class AnalytikaRecorder with WidgetsBindingObserver {
  /// Where the analytics are written.
  final AnalytikaStore store;

  /// How the analytics record.
  final AnalytikaOptions options;

  /// What follows the setup of the device.
  final ContextTracker tracker;

  /// What records the run of this launch.
  late final RunRecorder runs;
  final ActiveClock _launchClock;
  final MonotonicClock _time = MonotonicClock();
  LiveSession? _session;
  DateTime? _backgroundAt;
  Duration? _coldStart;
  String? _appVersion;
  bool _isForeground = true;
  bool _isDisposed = false;
  bool _isSessionStartedBefore = false;
  DateTime? _nextPurgeAt;
  Future<void> _describing = Future<void>.value();

  /// How long between two deletions of the old sessions while the
  /// analytics run: the first one is made when they start.
  static const Duration purgePeriod = Duration(days: 1);

  /// A recorder writing to [store], whose tables it closes, as
  /// [options] says, with the setup of the device from [device].
  AnalytikaRecorder({
    required this.store,
    required this.options,
    required AnalytikaDeviceSource device,
    required this._launchClock,
  }) : tracker = ContextTracker() {
    runs = RunRecorder(
      store: store.runs,
      context: tracker,
      device: device,
      now: _time.now,
      isForeground: _isForeground,
    );
  }

  /// The session being recorded, `null` before [start] and after
  /// [dispose].
  SessionId? get sessionId => _session?.id;

  /// Completes once the version of the app, the app and the device are
  /// read.
  Future<void> get describing => Future.wait([_describing, runs.describing]);

  /// Starts following the app, hands the screens of the app what they
  /// write with, and starts the run and the first session.
  void start() {
    final binding = WidgetsBinding.instance..addObserver(this);
    _isForeground = binding.lifecycleState.isForeground;
    tracker.start();
    AnalytikaLink.initialize(
      records: store.screenRecords(() => tracker.context),
      time: _time,
      isForeground: _isForeground,
    );
    runs
      ..start()
      ..foregroundChanged(_isForeground);
    if (!binding.firstFrameRasterized) {
      binding.addPostFrameCallback((_) => _onFirstFrame());
    }
    _describing = _describe();
    _nextPurgeAt = _time.now().add(purgePeriod);
    _openRun();
    _startSession(ScreenArrival.push);
  }

  /// Ends the session and the run, until [startSessionForTest]: for a
  /// test that needs several sessions in one launch of its process.
  @visibleForTesting
  void endSessionForTest() {
    _endSession(at: _time.now());
    runs.close();
  }

  /// Starts a new run and a new session after [endSessionForTest], without
  /// counting a new launch.
  @visibleForTesting
  void startSessionForTest() {
    runs.open();
    _startSession(ScreenArrival.resume);
  }

  /// Sets how the user came into the current session.
  void setEntrySource(EntrySource source) {
    final session = _session;
    if (session != null) {
      guardWrite(
        action: 'save the entry source',
        write: () => store.sessions.setEntrySource(id: session.id, source: source),
      );
    }
  }

  /// Writes [draft] to the session, as made at [at], now when it is left
  /// out: through the screens of the app when they are attached, which
  /// count it in the visit on top, else to the session alone.
  void interaction({required InteractionDraft draft, DateTime? at}) {
    final session = _session;
    if (session == null) return;
    final time = at ?? _time.now();
    if (AnalytikaLink.interaction(draft: draft, at: time)) return;
    guardWrite(
      action: 'write the interaction ${draft.kind.name}',
      write: () => store.interactions.insert(sessionId: session.id, visitId: null, at: time, draft: draft),
    );
  }

  /// Writes the event [name] with [fields] to the session and the visit on
  /// top, as tracked at [at], now when it is left out.
  void track({required AnalytikaEventName name, required Map<String, Object?> fields, DateTime? at}) {
    final session = _session;
    if (session == null) return;
    guardWrite(
      action: 'write the event ${name.value}',
      write: () => store.events.insert(
        sessionId: session.id,
        visitId: AnalytikaLink.visitId,
        at: at ?? _time.now(),
        name: name,
        fields: fields,
      ),
    );
  }

  /// Writes what the run, the session and the visit on top counted so far,
  /// telling no stream, so that a read sees them up to now.
  void flush() {
    runs.flush();
    final session = _session;
    if (session == null) return;
    final now = _time.now();
    AnalytikaLink.flush();
    guardWrite(
      action: 'write the session',
      write: () => store.sessions.touch(id: session.id, endedAt: now, activeTime: session.clock.elapsed),
    );
  }

  /// Ends the session and the run, stops following the app, and releases
  /// the lease of the database, which closes it when no other module holds
  /// one.
  ///
  /// It waits for the description of the app and the device, so that it
  /// is not written to a closed database.
  Future<void> dispose() => _stop(() {
    _endSession(at: _backgroundAt ?? _time.now());
    runs.close();
  });

  /// Stops following the app and releases the lease of the database
  /// without ending the session, the visit nor the run, as when the system
  /// stops the app.
  Future<void> abandon() => _stop(() {});

  /// Stops following the app, waits for the description of the app and
  /// the device, runs [end], then releases the store and the lease.
  Future<void> _stop(VoidCallback end) async {
    _isDisposed = true;
    AnalytikaLink.stop();
    WidgetsBinding.instance.removeObserver(this);
    tracker.stop();
    try {
      await runs.dispose();
      await _describing;
      end();
    } finally {
      AnalytikaLink.dispose();
      await store.dispose();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isForeground = state.isForeground;
    if (isForeground == _isForeground) return;
    _isForeground = isForeground;
    runs.foregroundChanged(isForeground);
    if (isForeground) {
      _onForeground();
    } else {
      _onBackground();
    }
  }

  void _onBackground() {
    _backgroundAt = _time.now();
    _session?.clock.pause();
    AnalytikaLink.foreground(false);
    flush();
    AnalytikaLink.flush(isNotifying: true);
  }

  void _onForeground() {
    final backgroundAt = _backgroundAt;
    _backgroundAt = null;
    final session = _session;
    if (session == null) {
      AnalytikaLink.foreground(true);
      return;
    }
    if (backgroundAt != null && _time.now().difference(backgroundAt) >= options.sessionTimeout) {
      _endSession(at: backgroundAt, exit: ScreenExit.background);
      AnalytikaLink.foreground(true);
      _startSession(ScreenArrival.resume);
      return;
    }
    session.clock.resume();
    AnalytikaLink.foreground(true);
  }

  /// Starts the run of this launch, and counts the launch on its day.
  void _openRun() {
    runs.open();
    if (runs.runId != null) {
      guardWrite(
        action: 'count the launch',
        write: () => store.settings.countDay(at: _time.now(), launches: 1),
      );
    }
  }

  /// Starts a session, the launch session when it is the first one since
  /// the app started, which gets the time to the first frame.
  void _startSession(ScreenArrival arrival) {
    final now = _time.now();
    final isLaunch = !_isSessionStartedBefore;
    _isSessionStartedBefore = true;
    _purgeIfDue(now);
    guardWrite(
      action: 'start a session',
      write: () {
        final settings = store.settings.read();
        final number = settings.sessionCount + 1;
        store.settings
          ..saveSessionCount(number)
          ..keepFirstLaunch(now)
          ..countDay(at: now, sessions: 1);
        _keepRetention(firstLaunchAt: settings.firstLaunchAt, now: now);
        final lastEnd = store.sessions.lastEnd();
        final id = store.sessions.insert(
          number: number,
          startedAt: now,
          entrySource: EntrySource.unknown,
          buildMode: AnalytikaBuildMode.current,
          context: store.contexts.rowOf(tracker.context),
          sincePrevious: lastEnd == null ? null : _atLeastZero(now.difference(lastEnd)),
          appVersion: _appVersion,
          runId: runs.runId,
        );
        _session = LiveSession(id: id, startedAt: now, isLaunch: isLaunch, isForeground: _isForeground);
        final coldStart = _coldStart;
        if (isLaunch && coldStart != null) {
          store.sessions.setColdStart(id: id, coldStart: coldStart);
        }
        final version = _appVersion;
        if (version != null) {
          store.settings.keepFirstVersion(version);
        }
      },
    );
    final session = _session;
    if (session != null) {
      AnalytikaLink.startSession(session: session, arrival: arrival, now: now);
    }
  }

  /// Deletes the sessions older than the retention at [now], or dated too
  /// far after it, except the run of this launch, when a [purgePeriod] has
  /// passed since the last time, or the clock moved back since it.
  void _purgeIfDue(DateTime now) {
    final nextPurgeAt = _nextPurgeAt;
    if (nextPurgeAt == null) return;
    if (now.isBefore(nextPurgeAt) && nextPurgeAt.difference(now) <= purgePeriod) return;
    _nextPurgeAt = now.add(purgePeriod);
    guardWrite(
      action: 'delete the old sessions',
      write: () => store.purge(now: now, retention: options.retention, keepRun: runs.runId),
    );
  }

  /// Keeps the day of retention that [now] is after [firstLaunchAt], when
  /// it is one of the days the retention follows.
  void _keepRetention({required DateTime? firstLaunchAt, required DateTime now}) {
    if (firstLaunchAt == null) return;
    final days = calendarDaysBetween(from: firstLaunchAt, to: now);
    for (final day in RetentionDay.values) {
      if (day.days == days) {
        store.settings.keepRetained(day);
      }
    }
  }

  void _endSession({required DateTime at, ScreenExit exit = ScreenExit.sessionEnd}) {
    final session = _session;
    if (session == null) return;
    AnalytikaLink.endSession(exit: exit, at: at);
    guardWrite(
      action: 'end the session',
      write: () => store.sessions.update(id: session.id, endedAt: at, activeTime: session.clock.elapsed),
    );
    _session = null;
  }

  void _onFirstFrame() {
    if (_isDisposed) return;
    final coldStart = _launchClock.elapsed;
    _coldStart = coldStart;
    final session = _session;
    if (session != null && session.isLaunch) {
      guardWrite(
        action: 'write the cold start',
        write: () => store.sessions.setColdStart(id: session.id, coldStart: coldStart),
      );
    }
  }

  Future<void> _describe() async {
    final version = (await runs.app)?.version;
    if (version == null || version.isEmpty || _isDisposed) return;
    _appVersion = version;
    final session = _session;
    if (session == null) return;
    guardWrite(
      action: 'write the version',
      write: () {
        store.sessions.setAppVersion(id: session.id, version: version);
        store.settings.keepFirstVersion(version);
      },
    );
  }

  static Duration _atLeastZero(Duration duration) => duration.isNegative ? Duration.zero : duration;
}

/// Whether the app is in the foreground in a state of its lifecycle:
/// resumed, or inactive under a system dialog, but not hidden nor paused.
extension on AppLifecycleState? {
  bool get isForeground => switch (this) {
    null || AppLifecycleState.resumed || AppLifecycleState.inactive => true,
    AppLifecycleState.hidden || AppLifecycleState.paused || AppLifecycleState.detached => false,
  };
}
