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

import 'package:fiber_services_analytika/src/model/recorded_event.dart';
import 'package:fiber_services_analytika/src/read/event/event_page_request.dart';
import 'package:flutter/foundation.dart';

/// A page of events, with the request of the next one.
@immutable
final class EventPage {
  /// The events of the page, in the order of its query.
  final List<RecordedEvent> events;

  /// The request of the next page, `null` on the last page.
  final EventPageRequest? next;

  /// A page of [events], followed by the page of [next].
  @internal
  const EventPage({required this.events, this.next});

  @override
  bool operator ==(Object other) =>
      other is EventPage &&
      other.next == next &&
      listEquals(other.events.map((event) => event.id).toList(), events.map((event) => event.id).toList());

  @override
  int get hashCode => Object.hash(next, Object.hashAll(events.map((e) => e.id)));
}
