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

import 'package:fiber_analytika/src/columns/json_object_column.dart';
import 'package:fiber_analytika/src/model/analytika_event_name.dart';
import 'package:fiber_analytika/src/model/screen_name.dart';
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/stored/json_object.dart';
import 'package:fiber_database/fiber_database.dart';

/// A custom event with the screen of the visit it was tracked during: a
/// row of the view `analytika_event_lines`, which the reads of the events
/// filter, order and page.
@DatabaseView(
  name: 'event_lines',
  query:
      'SELECT events.id AS id, events.session_id AS session_id, '
      'events.at AS at, events.name AS name, events.fields AS fields, '
      'visits.screen AS screen FROM analytika_events AS events '
      'LEFT JOIN analytika_screen_visits AS visits '
      'ON visits.id = events.visit_id',
)
final class EventLine {
  /// The key of the event, in the order of the events.
  final int id;

  /// The session it was tracked in.
  final SessionId sessionId;

  /// When it was tracked.
  final DateTime at;

  /// Its name.
  final AnalytikaEventName name;

  /// Its fields.
  @Convert(JsonObjectColumn())
  final JsonObject fields;

  /// The screen it was tracked on, `null` outside of any visit.
  final ScreenName? screen;

  /// The line of an event.
  const EventLine({
    required this.id,
    required this.sessionId,
    required this.at,
    required this.name,
    required this.fields,
    required this.screen,
  });
}
