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

import 'package:fiber_analytika/src/dao/analytika_daos.dart';
import 'package:fiber_analytika/src/dao/visit_counters.dart';
import 'package:fiber_analytika/src/feed/analytika_feed.dart';
import 'package:fiber_analytika/src/feed/analytika_table.dart';
import 'package:fiber_analytika/src/link/screen_records.dart';
import 'package:fiber_analytika/src/model/adoption/feature_kind.dart';
import 'package:fiber_analytika/src/model/adoption/feature_name.dart';
import 'package:fiber_analytika/src/model/analytika_context.dart';
import 'package:fiber_analytika/src/model/interaction_kind.dart';
import 'package:fiber_analytika/src/model/screen_arrival.dart';
import 'package:fiber_analytika/src/model/screen_exit.dart';
import 'package:fiber_analytika/src/model/screen_name.dart';
import 'package:fiber_analytika/src/model/screen_parameter.dart';
import 'package:fiber_analytika/src/model/scrollable_name.dart';
import 'package:fiber_analytika/src/model/section_name.dart';
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/stored/interaction_draft.dart';
import 'package:fiber_analytika/src/stored/replay_kind.dart';
import 'package:fiber_analytika/src/stored/visit_id.dart';

/// The [ScreenRecords] of the DAOs: what the services hand to the app once
/// they opened the database.
///
/// Each write goes to the DAO of its table and tells the feed which table it
/// changed, so the reads of the services follow what the app writes as
/// they follow their own writes.
///
/// ```dart
/// AnalytikaLink.open(
///   records: DaoScreenRecords(
///     daos: daos,
///     feed: feed,
///     context: () => tracker.context,
///   ),
///   time: time,
///   isForeground: true,
/// );
/// ```
final class DaoScreenRecords implements ScreenRecords {
  final AnalytikaDaos _daos;
  final AnalytikaFeed _feed;
  final AnalytikaContext Function() _context;

  /// Writes through [_daos], telling [_feed], with the setup of the device
  /// that [_context] gives.
  DaoScreenRecords({required this._daos, required this._feed, required this._context});

  @override
  void inTransaction(void Function() write) => _daos.transaction(write);

  @override
  VisitId insertVisit({
    required SessionId sessionId,
    required ScreenName screen,
    required int position,
    required int depth,
    required ScreenArrival arrival,
    required DateTime openedAt,
    required bool isPingPong,
    Map<String, Object?>? arguments,
    List<ScreenParameter> parameters = const [],
  }) {
    final id = _daos.visits.insert(
      sessionId: sessionId,
      screen: screen,
      position: position,
      depth: depth,
      arrival: arrival,
      openedAt: openedAt,
      context: _daos.contexts.rowOf(_context()),
      isPingPong: isPingPong,
      arguments: arguments,
      parameters: parameters,
    );
    _feed
      ..changed(AnalytikaTable.visits)
      ..changed(AnalytikaTable.paths);
    return id;
  }

  @override
  void writeVisit({required VisitCounters visit, ScreenExit? exit, DateTime? closedAt, bool isNotifying = true}) {
    _daos.visits.writeCounters(visit, exit: exit, closedAt: closedAt);
    if (isNotifying) {
      _feed.changed(AnalytikaTable.visits);
      if (exit != null) {
        _feed.changed(AnalytikaTable.paths);
      }
    }
  }

  @override
  void saveScroll({required VisitId visitId, required ScrollableName scrollable, required int maxPercent}) =>
      _daos.visits.saveScroll(visitId: visitId, scrollable: scrollable, maxPercent: maxPercent);

  @override
  void saveSection({
    required VisitId visitId,
    required SectionName name,
    required Duration firstVisibleAt,
    required Duration? seenAt,
    required Duration visibleTime,
    required int? order,
  }) => _daos.visits.saveSection(
    visitId: visitId,
    name: name,
    firstVisibleAt: firstVisibleAt,
    seenAt: seenAt,
    visibleTime: visibleTime,
    order: order,
  );

  @override
  void insertInteraction({
    required SessionId sessionId,
    required VisitId? visitId,
    required DateTime at,
    required InteractionDraft draft,
  }) {
    _daos.interactions.insert(sessionId: sessionId, visitId: visitId, at: at, draft: draft);
    _feed.changed(AnalytikaTable.interactions);
  }

  @override
  void touchSession({required SessionId id, required DateTime endedAt, required Duration activeTime}) {
    _daos.sessions.touch(id: id, endedAt: endedAt, activeTime: activeTime);
    _feed.changed(AnalytikaTable.sessions);
  }

  @override
  void countInHeatmap({
    required ScreenName screen,
    required InteractionKind kind,
    required double x,
    required double y,
  }) => _daos.insights.countInHeatmap(screen: screen, kind: kind, x: x, y: y);

  @override
  void countFeature({
    required FeatureKind kind,
    required FeatureName name,
    required DateTime at,
    required SessionId sessionId,
  }) => _daos.insights.countFeature(kind: kind, name: name, at: at, sessionId: sessionId);

  @override
  void insertReplay({
    required SessionId sessionId,
    required DateTime at,
    required ReplayKind kind,
    String? name,
    int? amount,
  }) => _daos.insights.insertReplay(sessionId: sessionId, at: at, kind: kind, name: name, amount: amount);
}
