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
import 'package:fiber_services_analytika/src/model/recorded_event.dart';
import 'package:fiber_services_analytika/src/read/event/event_cursor.dart';
import 'package:fiber_services_analytika/src/read/event/event_order.dart';
import 'package:fiber_services_analytika/src/read/event/event_query.dart';
import 'package:fiber_services_analytika/src/store/settings/analytika_settings.dart';
import 'package:fiber_services_analytika/src/track/event_fields.dart';
import 'package:meta/meta.dart';

/// The reads of the custom events: those an `EventQuery` takes, their
/// count, and the time to the first event of a name.
@internal
final class EventQueries {
  final AnalytikaDaos _daos;

  /// The reads of the events of [daos].
  const EventQueries(AnalytikaDaos daos) : _daos = daos;

  /// The events [query] takes, in its order, after [after] when given, up
  /// to [limit], which replaces the limit of [query] when given.
  List<RecordedEvent> where({required EventQuery query, EventCursor? after, int? limit}) {
    return [
      for (final line in _daos.events.lines(
        filter: _filterOf(query: query, after: after),
        limit: limit ?? query.limit,
      ))
        RecordedEvent(
          id: line.id,
          sessionId: line.sessionId,
          name: line.name,
          at: line.at,
          fields: EventFields.frozenObject(line.fields.values),
          screen: line.screen,
        ),
    ];
  }

  /// How many events [query] takes, up to its limit.
  int count(EventQuery query) => _daos.events.count(
    filter: _filterOf(query: query),
    limit: query.limit,
  );

  /// Whether [query] takes any event.
  bool exists(EventQuery query) => query.limit != 0 && _daos.events.exists(_filterOf(query: query));

  /// The time from the first launch to the first [name] event, `null`
  /// when it was not tracked, or when the first session is no longer kept.
  Duration? timeToFirst(AnalytikaEventName name) {
    final firstLaunchAt = AnalytikaSettings.read(_daos).firstLaunchAt;
    if (firstLaunchAt == null || !_daos.sessions.isFirstKept()) return null;
    return _daos.events.firstAt(name)?.difference(firstLaunchAt);
  }

  /// The filter of the data layer that takes the events of [query], after
  /// [after] in its order when given.
  static EventFilter _filterOf({required EventQuery query, EventCursor? after}) => EventFilter(
    names: query.names,
    session: query.session,
    from: query.from,
    to: query.to,
    afterId: after?.eventId,
    isNewestFirst: query.order == EventOrder.newestFirst,
  );
}
