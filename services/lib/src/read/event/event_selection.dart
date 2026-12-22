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
import 'package:fiber_observable/fiber_observable.dart';
import 'package:fiber_services_analytika/src/model/recorded_event.dart';
import 'package:fiber_services_analytika/src/read/analytika_observable.dart';
import 'package:fiber_services_analytika/src/read/event/event_query.dart';
import 'package:fiber_services_analytika/src/read/read_equality.dart';
import 'package:meta/meta.dart';

/// The custom events a query takes, as a read, with their [count] and
/// whether one [isExisting].
///
/// ```dart
/// final paid = Analytika.events.named(const AnalytikaEventName('cart_paid'));
/// final latest = paid.value;
/// paid.count.stream.listen((count) => print('$count payments'));
/// ```
final class EventSelection extends AnalytikaObservable<List<RecordedEvent>> {
  static const List<AnalytikaTable> _tables = [AnalytikaTable.events];
  static final ObservableEquality<List<RecordedEvent>> _sameEvents = ReadEqualities.listsBy((event) => event.toJson());

  /// Which events the selection takes.
  final EventQuery query;

  /// The events [query] takes.
  @internal
  EventSelection.internal(this.query)
    : super.query(
        check: query.check,
        read: (queries) => queries.events.where(query: query),
        same: _sameEvents,
        tables: _tables,
      );

  /// How many events the query takes, up to its limit.
  AnalytikaObservable<int> get count => AnalytikaObservable.query(
    check: query.check,
    read: (queries) => queries.events.count(query),
    same: ReadEqualities.values(),
    tables: _tables,
  );

  /// Whether the query takes any event.
  AnalytikaObservable<bool> get isExisting => AnalytikaObservable.query(
    check: query.check,
    read: (queries) => queries.events.exists(query),
    same: ReadEqualities.values(),
    tables: _tables,
  );
}
