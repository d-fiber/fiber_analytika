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
import 'package:fiber_analytika/src/model/analytika_event_name.dart';
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/views/event_line.dart';
import 'package:fiber_database/fiber_database.dart';
import 'package:meta/meta.dart';

/// The custom events a read takes: the conditions of a query of the view
/// `analytika_event_lines`, each one left out when `null`.
///
/// ```dart
/// final paid = EventFilter(
///   names: const [AnalytikaEventName('paid')],
///   from: DateTime.utc(2026, 11),
/// );
/// daos.events.lines(filter: paid, limit: 20);
/// ```
@immutable
final class EventFilter {
  /// The names of the events taken, every name when `null`.
  final Iterable<AnalytikaEventName>? names;

  /// The session the events belong to, every session when `null`.
  final SessionId? session;

  /// The first time taken, included.
  final DateTime? from;

  /// The time the events are taken before, excluded.
  final DateTime? to;

  /// The id of the event the events come after, in the order of
  /// [isNewestFirst]: those with a smaller id when it is `true`, a larger
  /// one when it is `false`.
  final int? afterId;

  /// Whether the events are read the latest first.
  final bool isNewestFirst;

  /// A filter of the events, every event when nothing is given.
  const EventFilter({this.names, this.session, this.from, this.to, this.afterId, this.isNewestFirst = false});

  /// The events of [lines] this filter takes, in no order.
  ViewQuery<EventLine, EventLineWhere> of(ViewClient<EventLine, EventLineWhere> lines) {
    final names = this.names;
    final session = this.session;
    final from = this.from;
    final to = this.to;
    final afterId = this.afterId;
    if (names == null && session == null && from == null && to == null && afterId == null) {
      return lines.all;
    }
    return lines.where((e) {
      if (names != null) {
        e.name.isIn(names);
      }
      if (session != null) {
        e.sessionId.eq(session);
      }
      if (from != null) {
        e.at.gte(from);
      }
      if (to != null) {
        e.at.lt(to);
      }
      if (afterId != null) {
        if (isNewestFirst) {
          e.id.lt(afterId);
        } else {
          e.id.gt(afterId);
        }
      }
      return e;
    });
  }
}
