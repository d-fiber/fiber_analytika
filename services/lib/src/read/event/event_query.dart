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
import 'package:fiber_parity/fiber_parity.dart';
import 'package:fiber_services_analytika/src/error/analytika_exception.dart';
import 'package:fiber_services_analytika/src/read/event/event_order.dart';
import 'package:flutter/foundation.dart';

/// Which custom events a read takes: those of [names], of [session],
/// tracked from [from], included, to [to], excluded, in [order], up to
/// [limit].
///
/// ```dart
/// final paid = Analytika.events.where(
///   EventQuery(names: {const AnalytikaEventName('cart_paid')}, limit: 20),
/// );
/// ```
@immutable
final class EventQuery with Parity {
  /// The names of the events taken, every name when `null`. An empty set
  /// takes no event.
  final Set<AnalytikaEventName>? names;

  /// The session whose events are taken, every session when `null`.
  final SessionId? session;

  /// The earliest time of an event taken, included, any when `null`.
  final DateTime? from;

  /// The time before which an event is taken, excluded, any when `null`.
  final DateTime? to;

  /// How many events are taken at most, all of them when `null`.
  final int? limit;

  /// The order of the events.
  final EventOrder order;

  /// A query of the events, every event kept, the newest first, when each
  /// filter is left out.
  const EventQuery({this.names, this.session, this.from, this.to, this.limit, this.order = EventOrder.newestFirst});

  /// Throws an [AnalytikaException] of code `invalidQuery` when [limit] is
  /// negative or [to] is before [from].
  @internal
  void check() {
    final limit = this.limit;
    if (limit != null && limit < 0) {
      throw AnalytikaException.invalidQuery('the limit is $limit: give 0 or more, or nothing for every event.');
    }
    final from = this.from;
    final to = this.to;
    if (from != null && to != null && to.isBefore(from)) {
      throw AnalytikaException.invalidQuery('the end $to is before the start $from.');
    }
  }

  @override
  void props(ParityProps props) => props
    ..value(name: 'names', value: names)
    ..value(name: 'session', value: session)
    ..value(name: 'from', value: from)
    ..value(name: 'to', value: to)
    ..value(name: 'limit', value: limit)
    ..value(name: 'order', value: order);
}
