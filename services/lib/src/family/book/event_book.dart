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

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_services_analytika/src/analytika_state.dart';
import 'package:fiber_services_analytika/src/error/analytika_exception.dart';
import 'package:fiber_services_analytika/src/model/analytika_event.dart';
import 'package:fiber_services_analytika/src/model/recorded_event.dart';
import 'package:fiber_services_analytika/src/read/analytika_observable.dart';
import 'package:fiber_services_analytika/src/read/event/event_cursor.dart';
import 'package:fiber_services_analytika/src/read/event/event_order.dart';
import 'package:fiber_services_analytika/src/read/event/event_page.dart';
import 'package:fiber_services_analytika/src/read/event/event_page_request.dart';
import 'package:fiber_services_analytika/src/read/event/event_query.dart';
import 'package:fiber_services_analytika/src/read/event/event_selection.dart';
import 'package:fiber_services_analytika/src/read/read_analytika.dart';
import 'package:fiber_services_analytika/src/read/read_equality.dart';
import 'package:meta/meta.dart';

/// The custom events of the app, reached through `Analytika.events`:
/// [track] records one, and the reads give them back by session, name,
/// time or page.
///
/// ```dart
/// Analytika.events.track(const CartPaid(items: 3, method: PaymentMethod.card));
/// final latest = Analytika.events.latest(20).value;
/// Analytika.events.named(CartPaid.eventName).count.stream.listen(print);
/// ```
///
/// The reads give the event tracked last first unless their query says
/// otherwise. Their `value` throws an `AnalytikaException` before
/// `Analytika.initialize()`, and their `stream` gives it as an error.
final class EventBook {
  /// The events of `Analytika.events`, which is how an app reaches them.
  @internal
  const EventBook.internal();

  /// Records [event] in the current session, on the screen on top.
  ///
  /// Before `Analytika.initialize()`, and after `Analytika.dispose()`, it is
  /// kept in memory and written by the next `Analytika.initialize()`.
  ///
  /// Throws an `AnalytikaException` of code
  /// `AnalytikaErrorCode.emptyEventName` when the name of [event] is empty,
  /// before `Analytika.initialize()` too.
  void track(AnalytikaEvent event) => AnalytikaState.track(event);

  /// Every event kept.
  EventSelection get all => where(const EventQuery());

  /// How many events are kept: `all.count`.
  AnalytikaObservable<int> get count => all.count;

  /// The [count] events tracked last, all of them when fewer are kept.
  ///
  /// Its reads throw an `AnalytikaException` of code `invalidQuery` when
  /// [count] is negative.
  EventSelection latest(int count) => where(EventQuery(limit: count));

  /// The events of [name].
  EventSelection named(AnalytikaEventName name) => where(EventQuery(names: {name}));

  /// The events of the session [session], in the order it tracked them.
  EventSelection ofSession(SessionId session) => where(EventQuery(session: session, order: EventOrder.oldestFirst));

  /// The events tracked from [start], included, to [end], excluded.
  ///
  /// Its reads throw an `AnalytikaException` of code `invalidQuery` when
  /// [end] is before [start].
  EventSelection between({required DateTime start, required DateTime end}) => where(EventQuery(from: start, to: end));

  /// The events [query] takes, with their count and whether one exists.
  ///
  /// Its reads throw an `AnalytikaException` of code `invalidQuery` for a
  /// negative limit, or an end before its start.
  EventSelection where(EventQuery query) => EventSelection.internal(query);

  /// The page of events [request] asks for, with the request of the next
  /// page.
  ///
  /// A page ends on an [EventCursor] that names its last event, so the
  /// pages that follow neither repeat nor skip an event when events are
  /// tracked or deleted meanwhile. With [EventOrder.newestFirst], an event
  /// tracked after the first page was read shows up in a new first page,
  /// not in the next pages. The last page has no next request, even when
  /// it is full.
  ///
  /// Its reads throw an `AnalytikaException` of code `invalidQuery` when
  /// the size of [request] is below 1, or its query cannot run.
  AnalytikaObservable<EventPage> page(EventPageRequest request) => AnalytikaObservable.stored(
    read: () => _pageOf(request),
    same: ReadEqualities.values(),
    tables: const [AnalytikaTable.events],
  );

  static EventPage _pageOf(EventPageRequest request) {
    final size = request.size;
    if (size < 1) {
      throw AnalytikaException.invalidQuery('the page size is $size: give 1 or more.');
    }
    request.query.check();
    final read = readAnalytika(
      read: (queries) => queries.events.where(query: request.query, after: request.after, limit: size + 1),
    );
    if (read.length <= size) {
      return EventPage(events: List<RecordedEvent>.unmodifiable(read));
    }
    final events = List<RecordedEvent>.unmodifiable(read.take(size));
    return EventPage(
      events: events,
      next: EventPageRequest(query: request.query, size: size, after: EventCursor(events.last.id)),
    );
  }
}
