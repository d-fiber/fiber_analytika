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
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/stored/json_object.dart';
import 'package:fiber_analytika/src/stored/visit_id.dart';
import 'package:fiber_analytika/src/tables/session_row.dart';
import 'package:fiber_analytika/src/tables/visit_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// One custom event: a row of `analytika_events`, deleted with its session
/// or its visit.
@Table(
  name: 'events',
  indexes: [
    Index(['sessionId', 'at']),
  ],
)
final class EventRow {
  /// The key the database gave it, in the order of the events.
  @PrimaryKey.rowId()
  final int id;

  /// The session it was tracked in.
  @References(table: SessionRow, onDelete: OnChange.cascade)
  final SessionId sessionId;

  /// The visit it was tracked during, `null` outside of any.
  @References(table: VisitRow, onDelete: OnChange.cascade)
  @Indexed()
  final VisitId? visitId;

  /// When it was tracked.
  final DateTime at;

  /// Its name.
  @Indexed()
  final AnalytikaEventName name;

  /// Its fields, as JSON.
  @Convert(JsonObjectColumn())
  final JsonObject fields;

  /// The row of an event.
  const EventRow({
    required this.id,
    required this.sessionId,
    required this.at,
    required this.name,
    required this.fields,
    this.visitId,
  });
}
