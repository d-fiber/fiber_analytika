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
import 'package:fiber_analytika/recording.dart';
import 'package:fiber_app_analytika/src/screen/navigation/shown_screen.dart';
import 'package:fiber_app_analytika/src/screen/visit/visit_recorder.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// What the screens of the app hold while it runs: the screen on top, what
/// was captured before the services opened, and the recorder of the visit
/// on top while they are open.
///
/// It is the [AnalytikaScreenPort] the app attaches to `AnalytikaLink` the
/// first time the capture writes, so that the sessions of the services
/// open and close its visits; `AnalytikaRecording` is its face for the
/// capture.
@internal
// The app has one analytics, recorded from anywhere, so its members are
// static.
// ignore: avoid_classes_with_only_static_members
abstract final class ScreenState {
  static final _Port _port = _Port();
  static final PendingCaptures<_PendingInteraction> _pending = PendingCaptures(AnalytikaLink.pendingLimit);
  static ShownScreen? _screen;
  static int? _pendingScroll;
  static bool _isRecordingScreens = true;
  static bool _isRecordingFrames = true;
  static VisitRecorder? _visits;
  static bool _isLive = false;

  /// Attaches the screens to `AnalytikaLink`, at once when the services
  /// already opened.
  static void attach() => AnalytikaLink.attach(_port);

  /// The screen on top, `null` before one and once the services stop.
  static ShownScreen? get screen => _screen;

  /// The recorder of the visits while the services are open and running.
  static VisitRecorder? get live => _isLive ? _visits : null;

  /// Whether the visits of screens are recorded.
  static bool get isRecordingScreens => _isRecordingScreens;

  static set isRecordingScreens(bool value) {
    if (value == _isRecordingScreens) return;
    _isRecordingScreens = value;
    final visits = live;
    final time = AnalytikaLink.time;
    if (value && visits != null && visits.visit == null && time != null) {
      _openVisitOfScreen(arrival: ScreenArrival.resume, now: time.now());
    }
  }

  /// Whether the frames of the visit on top are counted.
  static bool get isRecordingFrames => _isRecordingFrames;

  static set isRecordingFrames(bool value) {
    _isRecordingFrames = value;
    _visits?.isRecordingFrames = value;
  }

  /// Ends the visit on top as [exit] and starts the visit of [screen]
  /// arrived by [arrival], in the session of the services.
  static void showScreen({required ShownScreen? screen, required ScreenExit exit, required ScreenArrival arrival}) {
    _screen = screen;
    _pendingScroll = null;
    final visits = live;
    final time = AnalytikaLink.time;
    if (visits == null || time == null || AnalytikaLink.session == null) {
      return;
    }
    final now = time.now();
    visits.close(exit: exit, at: now);
    _openVisitOfScreen(arrival: arrival, now: now);
  }

  /// Writes [draft] to the session and the visit on top, or keeps it until
  /// the services open.
  static void record(InteractionDraft draft) {
    final time = AnalytikaLink.time;
    if (live != null && time != null) {
      _write(draft: draft, at: time.now());
    } else {
      _pending.add(_PendingInteraction(draft: draft, at: clock.now().toUtc()));
    }
  }

  /// Keeps [percent] as the scroll of the screen on top when it is deeper
  /// than the one kept, until the services open when they are not yet.
  static void scrolled(int percent) {
    final visits = live;
    if (visits != null) {
      visits.scrolled(percent);
      return;
    }
    final kept = _pendingScroll;
    if (kept == null || percent > kept) {
      _pendingScroll = percent;
    }
  }

  static void _write({required InteractionDraft draft, required DateTime at}) {
    final session = AnalytikaLink.session;
    final visits = _visits;
    if (session == null || visits == null) return;
    visits.interaction(session: session, draft: draft, at: at);
  }

  static void _openVisitOfScreen({required ScreenArrival arrival, required DateTime now}) {
    final session = AnalytikaLink.session;
    final screen = _screen;
    final visits = _visits;
    if (session == null || screen == null || visits == null) return;
    if (!_isRecordingScreens) return;
    visits.open(screen: screen, session: session, arrival: arrival, now: now, isForeground: AnalytikaLink.isForeground);
  }

  static void _addFrames(List<FrameTiming> timings) => _visits?.addFrames(timings);
}

/// An interaction captured before the services opened, with the time it
/// was made.
final class _PendingInteraction {
  final InteractionDraft draft;
  final DateTime at;

  const _PendingInteraction({required this.draft, required this.at});
}

/// [ScreenState] as the sessions of the services see it.
final class _Port implements AnalytikaScreenPort {
  @override
  VisitId? get visitId => ScreenState._visits?.visitId;

  @override
  void opened() {
    final records = AnalytikaLink.records;
    final time = AnalytikaLink.time;
    if (records == null || time == null) return;
    final binding = WidgetsBinding.instance;
    ScreenState._visits = VisitRecorder(records: records, time: time, clock: ActiveClock(true))
      ..isRecordingFrames = ScreenState._isRecordingFrames;
    ScreenState._isLive = true;
    binding.addTimingsCallback(ScreenState._addFrames);
    ScreenState._visits?.measureDisplay(binding.platformDispatcher);
  }

  @override
  void started() {
    for (final pending in ScreenState._pending.drain()) {
      ScreenState._write(draft: pending.draft, at: pending.at);
    }
    final scroll = ScreenState._pendingScroll;
    ScreenState._pendingScroll = null;
    if (scroll != null) {
      ScreenState.live?.scrolled(scroll);
    }
  }

  @override
  void sessionStarted({required ScreenArrival arrival, required DateTime now}) =>
      ScreenState._openVisitOfScreen(arrival: arrival, now: now);

  @override
  void sessionEnded({required ScreenExit exit, required DateTime at}) => ScreenState._visits?.close(exit: exit, at: at);

  @override
  void foreground(bool isForeground) => ScreenState._visits?.foreground(isForeground);

  @override
  void flush({required bool isNotifying}) => guardWrite(
    action: 'write the visit',
    write: () => ScreenState._visits?.write(isNotifying: isNotifying),
  );

  @override
  void interaction({required InteractionDraft draft, required DateTime at}) => ScreenState._write(draft: draft, at: at);

  @override
  void stopping() {
    ScreenState._isLive = false;
    ScreenState._screen = null;
    ScreenState._pending.clear();
    ScreenState._pendingScroll = null;
    ScreenState._visits?.stop();
    WidgetsBinding.instance.removeTimingsCallback(ScreenState._addFrames);
  }

  @override
  void closed() {
    ScreenState._isLive = false;
    ScreenState._visits = null;
  }
}
