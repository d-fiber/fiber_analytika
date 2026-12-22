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
import 'package:flutter/foundation.dart';

/// A custom event as the database keeps it, read back with
/// `Analytika.events`, with the session it was tracked in.
@immutable
final class RecordedEvent {
  /// The id of this event in the database.
  final int id;

  /// The session it was tracked in.
  final SessionId sessionId;

  /// The name of the event class.
  final AnalytikaEventName name;

  /// When it was tracked, in UTC.
  final DateTime at;

  /// The fields it was sent with, one per parameter of its `@Track`.
  final Map<String, Object?> fields;

  /// The screen on top when it was tracked.
  final ScreenName? screen;

  /// An event as the database keeps it.
  const RecordedEvent({
    required this.id,
    required this.sessionId,
    required this.name,
    required this.at,
    required this.fields,
    this.screen,
  });

  /// The event as JSON, for the export.
  Map<String, Object?> toJson() => withoutNulls({
    'id': id,
    'name': name.value,
    'at': at.toIso8601String(),
    'screen': screen?.value,
    'fields': fields,
  });
}
