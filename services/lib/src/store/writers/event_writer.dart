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
import 'package:meta/meta.dart';

/// The writes of the custom events and of the first time of each name,
/// through their DAO, each telling the streams of the events.
@internal
final class EventWriter {
  final EventDao _dao;
  final AnalytikaFeed _feed;

  /// The writes of the events of [daos], telling [_feed].
  EventWriter({required AnalytikaDaos daos, required this._feed}) : _dao = daos.events;

  /// Adds the event [name] with its [fields] to the session [sessionId],
  /// and keeps its first time.
  void insert({
    required SessionId sessionId,
    required VisitId? visitId,
    required DateTime at,
    required AnalytikaEventName name,
    required Map<String, Object?> fields,
  }) {
    _dao.insert(sessionId: sessionId, visitId: visitId, at: at, name: name, fields: fields);
    _feed.changed(AnalytikaTable.events);
  }
}
