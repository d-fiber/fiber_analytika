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
import 'package:fiber_services_analytika/src/analytika_state.dart';
import 'package:fiber_services_analytika/src/read/analytika_observable.dart';
import 'package:fiber_services_analytika/src/read/event/event_query.dart';
import 'package:fiber_services_analytika/src/read/read_equality.dart';
import 'package:fiber_services_analytika/src/track/analytika_sent.dart';
import 'package:fiber_services_analytika/src/track/event_fields.dart';
import 'package:fiber_services_analytika/src/track/track_capture.dart';
import 'package:meta/meta.dart';

/// One event of an `@Analytics` group: called, it sends the event, and its
/// reads tell how often and when it was sent.
///
/// The build of `fiber_services` writes one subclass per `@Track`, whose
/// `call` takes the parameters of the method, so a service reaches it as a
/// method and as a value:
///
/// ```dart
/// analytika.payment.succeeded(amountCents: 1200, method: PaymentMethod.card);
///
/// analytika.payment.succeeded.count;                          // Observable<int>
/// analytika.payment.succeeded.countSince(const Duration(days: 7));
/// analytika.payment.succeeded.lastAt;                         // Observable<DateTime?>
/// analytika.payment.succeeded.timeToFirst;                    // Observable<Duration?>
/// ```
///
/// An event is written with the screens and the taps of its session, so
/// the reads, the reports and the export of `Analytika` see it too. Each
/// read throws an `AnalytikaException` before `Analytika.initialize()`,
/// from its `value`, and as an error of its `stream`.
///
/// [T] is what a test reads back from `sent`, in
/// `package:fiber_services/testing.dart`.
@immutable
abstract base class AnalytikaTrack<T extends AnalytikaSent> {
  /// The longest name of an event, in characters: a longer one is refused
  /// with `AnalytikaErrorCode.eventTooLarge`.
  static const int maxNameLength = EventFields.maxNameLength;

  /// The most bytes the fields of one event take as UTF-8 JSON: larger
  /// fields are refused with `AnalytikaErrorCode.eventTooLarge`.
  static const int maxFieldsBytes = EventFields.maxBytes;
  static const List<AnalytikaTable> _events = [AnalytikaTable.events];

  /// The name the event is recorded with, such as `payment_succeeded`.
  final AnalytikaEventName name;

  /// The event recorded as [name], for a subclass.
  const AnalytikaTrack(this.name);

  /// How many events of [name] are kept.
  AnalytikaObservable<int> get count => AnalytikaObservable.query(
    read: (queries) => queries.events.count(EventQuery(names: {name})),
    same: ReadEqualities.values(),
    tables: _events,
  );

  /// How many events of [name] were sent in the last [window], up to now:
  /// its `value` reads the time now, and its `stream` moves when an event is
  /// written.
  AnalytikaObservable<int> countSince(Duration window) => AnalytikaObservable.query(
    read: (queries) => queries.events.count(EventQuery(names: {name}, from: clock.now().toUtc().subtract(window))),
    same: ReadEqualities.values(),
    tables: _events,
  );

  /// When the last event of [name] kept was sent, `null` when none is kept.
  AnalytikaObservable<DateTime?> get lastAt => AnalytikaObservable.query(
    read: (queries) => queries.events.where(query: EventQuery(names: {name}, limit: 1)).firstOrNull?.at,
    same: ReadEqualities.values(),
    tables: _events,
  );

  /// The time from the first launch to the first event of [name], known
  /// while the first session is kept: `null` when it was not sent, or once
  /// the retention or a clearing deleted the first session.
  AnalytikaObservable<Duration?> get timeToFirst => AnalytikaObservable.query(
    read: (queries) => queries.events.timeToFirst(name),
    same: ReadEqualities.values(),
    tables: const [AnalytikaTable.events, AnalytikaTable.sessions, AnalytikaTable.settings],
  );

  /// Records the event with [fields], one per parameter in snake_case, and
  /// keeps [sent] for a test that reads `sent`.
  ///
  /// The fields are copied when it is sent, so a map changed later leaves
  /// the event as it was sent, and a NaN or infinite number, at any depth,
  /// is recorded as `null`, which JSON can hold.
  ///
  /// Before `Analytika.initialize()`, the event is kept in memory and
  /// written by the next `Analytika.initialize()`. It throws an
  /// `AnalytikaException` when [name] is blank, longer than
  /// [maxNameLength], or when [fields] take more than [maxFieldsBytes];
  /// otherwise it never throws once the analytics run: a write that fails
  /// is dropped.
  @protected
  void send({required T sent, required Map<String, Object?> fields}) {
    TrackCapture.instance.add(name: name, sent: sent);
    AnalytikaState.track(name: name, fields: fields, type: runtimeType);
  }
}
