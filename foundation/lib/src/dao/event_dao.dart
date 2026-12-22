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

import 'package:fiber_analytika/gen/database/tables.g.dart';
import 'package:fiber_analytika/src/dao/analytika_dao.dart';
import 'package:fiber_analytika/src/dao/event_filter.dart';
import 'package:fiber_analytika/src/model/analytika_event_name.dart';
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/stored/json_object.dart';
import 'package:fiber_analytika/src/stored/visit_id.dart';
import 'package:fiber_analytika/src/tables/event_first_row.dart';
import 'package:fiber_analytika/src/views/event_line.dart';
import 'package:fiber_database/fiber_database.dart';

/// The reads and writes of the custom events, and of the first time of
/// each name, which outlives the retention.
///
/// The names whose first time is kept are remembered, so that an event of
/// a name already seen is one insert.
///
/// ```dart
/// daos.events.insert(
///   sessionId: session,
///   visitId: null,
///   at: DateTime.utc(2026, 11, 30),
///   name: const AnalytikaEventName('paid'),
///   fields: const {'items': 2},
/// );
/// daos.events.count(filter: const EventFilter()); // 1
/// ```
final class EventDao extends AnalytikaDao {
  final Set<AnalytikaEventName> _firstsKept = {};

  /// The DAO of the events of [tables].
  EventDao(super.tables);

  /// Adds the event [name] with its [fields] to the session [sessionId],
  /// during the visit [visitId], and keeps its first time.
  void insert({
    required SessionId sessionId,
    required VisitId? visitId,
    required DateTime at,
    required AnalytikaEventName name,
    required Map<String, Object?> fields,
  }) {
    tables.events
        .insert(EventRowDraft(sessionId: sessionId, visitId: visitId, at: at, name: name, fields: JsonObject(fields)))
        .orThrow();
    if (_firstsKept.add(name)) {
      tables.eventFirsts.insert(EventFirstRow(name: name, at: at));
    }
  }

  /// The first time [name] was tracked, `null` when it never was.
  EventFirstRow? firstOf(AnalytikaEventName name) => tables.eventFirsts.find(name);

  /// The first time [name] was tracked in the sessions kept, `null` when
  /// none of them tracked it.
  DateTime? firstAt(AnalytikaEventName name) =>
      tables.events.where((e) => e.name.eq(name)).order(column: (e) => e.at).limit(1).get().firstOrNull?.at;

  /// The events [filter] takes, ordered by id as [EventFilter.isNewestFirst]
  /// says, [limit] at most, every one when it is `null`.
  List<EventLine> lines({required EventFilter filter, int? limit}) {
    final ordered = filter.of(tables.eventLines).order(column: (e) => e.id, isDescending: filter.isNewestFirst);
    return (limit == null ? ordered : ordered.limit(limit)).get();
  }

  /// How many events [filter] takes, [limit] at most, every one when it
  /// is `null`.
  int count({required EventFilter filter, int? limit}) {
    final filtered = filter.of(tables.eventLines);
    return (limit == null ? filtered : filtered.limit(limit)).count();
  }

  /// Whether [filter] takes any event.
  bool exists(EventFilter filter) => filter.of(tables.eventLines).exists();

  /// How many events of each name are kept, in no order.
  List<Group<AnalytikaEventName, int>> countsByName() => tables.events.groupBy((e) => e.name).count().get();

  /// The session, the time and the name of each event of [names], in no
  /// order.
  List<Selected3<SessionId, DateTime, AnalytikaEventName>> occurrences(Iterable<AnalytikaEventName> names) => tables
      .events
      .where((e) => e.name.isIn(names))
      .select3(first: (e) => e.sessionId, second: (e) => e.at, third: (e) => e.name)
      .get();
}
