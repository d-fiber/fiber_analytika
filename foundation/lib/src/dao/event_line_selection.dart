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
import 'package:fiber_analytika/src/dao/event_filter.dart';
import 'package:fiber_analytika/src/views/event_line.dart';
import 'package:fiber_database/fiber_database.dart';

/// The custom events an [EventFilter] takes, each read with the screen of
/// its visit, ordered by id as [EventFilter.isNewestFirst] says.
///
/// Building it runs nothing: each operation runs its query again.
///
/// ```dart
/// final paid = daos.events.where(const EventFilter(names: [AnalytikaEventName('paid')]));
/// paid.get(limit: 20);
/// paid.count(); // every paid event
/// paid.delete();
/// ```
final class EventLineSelection extends ListSelection<EventLine> {
  final AnalytikaTables _tables;
  final EventFilter _filter;

  /// The events of `tables` that `filter` takes.
  const EventLineSelection({required this._tables, required this._filter});

  ViewQuery<EventLine, EventLineWhere> get _lines => _filter.of(_tables.eventLines);

  ViewQuery<EventLine, EventLineWhere> get _ordered =>
      _lines.order(column: (e) => e.id, isDescending: _filter.isNewestFirst);

  /// The events taken, [limit] at most, every one when it is `null`.
  @override
  List<EventLine> get({int? limit}) => (limit == null ? _ordered : _ordered.limit(limit)).get();

  @override
  Stream<List<EventLine>> stream() => _ordered.stream();

  /// How many events are taken, [limit] at most, every one when it is
  /// `null`.
  @override
  int count({int? limit}) => (limit == null ? _lines : _lines.limit(limit)).count();

  @override
  bool exists() => _lines.exists();

  /// Deletes the events taken, the rows of `analytika_events` behind them.
  @override
  void delete() => _tables.events.keys(_lines.get().map((e) => e.id).toList()).delete().orThrow();
}
