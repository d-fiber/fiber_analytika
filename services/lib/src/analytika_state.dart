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

import 'package:clock/clock.dart';
import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_observable/fiber_observable.dart';
import 'package:fiber_services_analytika/src/capture/pending/pending_capture.dart';
import 'package:fiber_services_analytika/src/error/analytika_exception.dart';
import 'package:fiber_services_analytika/src/error/dropped_event.dart';
import 'package:fiber_services_analytika/src/session/analytika_recorder.dart';
import 'package:fiber_services_analytika/src/share/analytika_sender.dart';
import 'package:fiber_services_analytika/src/store/queries/analytika_queries.dart';
import 'package:fiber_services_analytika/src/track/event_fields.dart';
import 'package:flutter/foundation.dart';

/// What the analytics hold while the app runs: the recorder and the
/// queries once `Analytika.initialize()` set them up, and what was
/// written before.
///
/// `Analytika` opens and closes it; its families read and write through
/// it, so that none of them imports `Analytika` back.
@internal
final class AnalytikaState {
  /// How many interactions and events written before
  /// `Analytika.initialize()` are kept, the oldest dropped past it.
  static const int pendingLimit = AnalytikaLink.pendingLimit;
  static final PendingCaptures<PendingCapture> _pending = PendingCaptures(pendingLimit);
  static AnalytikaRecorder? _recorder;
  static AnalytikaQueries? _queries;
  static AnalytikaSender? _sender;
  static final ObservableBoolean _isInitialized = ObservableBoolean();

  const AnalytikaState._();

  /// Whether [initialize] set the analytics up, until [dispose] or
  /// [forgetOpening].
  static Observable<bool> get isInitialized => _isInitialized.observable();

  /// The recorder while the analytics run, `null` before
  /// `Analytika.initialize()`.
  static AnalytikaRecorder? get recorder => _recorder;

  /// The sender given to `Analytika.initialize()`, `null` without one.
  static AnalytikaSender? get sender => _sender;

  /// The recorder, which throws an [AnalytikaException] before
  /// `Analytika.initialize()`.
  static AnalytikaRecorder requireRecorder() => _recorder ?? (throw const AnalytikaException.notInitialized());

  /// The queries, once the session and the visit on top wrote what they
  /// counted so far; throws an [AnalytikaException] before
  /// `Analytika.initialize()`.
  static AnalytikaQueries requireQueries() {
    final queries = _queries ?? (throw const AnalytikaException.notInitialized());
    _recorder?.flush();
    return queries;
  }

  /// Sets the analytics up on [recorder] and [queries], sending through
  /// [sender].
  static void initialize({
    required AnalytikaRecorder recorder,
    required AnalytikaQueries queries,
    required AnalytikaSender? sender,
  }) {
    _recorder = recorder;
    _queries = queries;
    _sender = sender;
    _isInitialized.set(true);
  }

  /// Writes to the recorder what was written before it was set up.
  static void replayPending() {
    final recorder = requireRecorder();
    for (final capture in _pending.drain()) {
      capture.replay(recorder);
    }
  }

  /// Forgets the recorder, the queries and the sender of an [initialize]
  /// that failed.
  static void forgetOpening() {
    _recorder = null;
    _queries = null;
    _sender = null;
    _isInitialized.set(false);
  }

  /// Forgets the recorder, the queries, the sender and what was written and
  /// not kept yet, and gives back the recorder to dispose, `null` when none
  /// was set up.
  static AnalytikaRecorder? dispose() {
    final recorder = _recorder;
    forgetOpening();
    _pending.clear();
    return recorder;
  }

  /// Records the event [name] with a copy of [fields], or keeps it until
  /// `Analytika.initialize()`; throws an [AnalytikaException] naming [type]
  /// when [name] is blank or the event too large, as [EventFields.checked]
  /// tells, and drops it when its fields hold themselves.
  static void track({required AnalytikaEventName name, required Map<String, Object?> fields, required Type type}) {
    final checked = EventFields.checked(name: name, fields: fields, type: type);
    if (checked == null) {
      AnalytikaIssues.report(DroppedEvent(name));
      return;
    }
    final recorder = _recorder;
    if (recorder != null) {
      recorder.track(name: name, fields: checked);
    } else {
      _pending.add(PendingEvent(name: name, fields: checked, at: clock.now().toUtc()));
    }
  }

  /// Writes [draft] to the current session, or keeps it until
  /// `Analytika.initialize()` when the database is not set up yet.
  static void record(InteractionDraft draft) {
    final recorder = _recorder;
    if (recorder != null) {
      recorder.interaction(draft: draft);
    } else {
      _pending.add(PendingInteraction(draft: draft, at: clock.now().toUtc()));
    }
  }
}
