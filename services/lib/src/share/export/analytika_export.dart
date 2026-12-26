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

import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_services_analytika/src/model/analytika_indicators.dart';
import 'package:fiber_services_analytika/src/model/analytika_session.dart';
import 'package:fiber_services_analytika/src/model/heatmap/tap_heatmap.dart';
import 'package:fiber_services_analytika/src/read/event/event_order.dart';
import 'package:fiber_services_analytika/src/read/event/event_query.dart';
import 'package:fiber_services_analytika/src/store/queries/analytika_queries.dart';
import 'package:meta/meta.dart';

/// The runs, the sessions and what they hold as the JSON the developer
/// receives.
///
/// The runs are those of the sessions exported. The indicators, the usage,
/// the adoption and the heatmaps are counts over every session kept, with
/// no data of the device.
@internal
final class AnalytikaExport {
  /// The version of the format, raised when a field changes meaning or a
  /// part is added, so that a server can read every version it receives.
  static const int version = 4;

  /// Where the visits, interactions and events are read.
  final AnalytikaQueries queries;

  /// The sessions exported, the latest first.
  final List<AnalytikaSession> sessions;

  /// The indicators kept apart from the sessions.
  final AnalytikaIndicators indicators;

  /// The export of [sessions], with their visits, interactions and events
  /// read from [queries].
  const AnalytikaExport({required this.queries, required this.sessions, required this.indicators});

  /// The export as indented JSON.
  String toJson() {
    final runs = queries.sessions.runsOf(sessions.map((session) => session.id).toList());
    return const JsonEncoder.withIndent('  ').convert({
      'format': 'analytika',
      'version': version,
      'exportedAt': clock.now().toUtc().toIso8601String(),
      ...withoutNulls({
        'firstLaunchAt': indicators.firstLaunchAt?.toIso8601String(),
        'firstVersion': indicators.firstVersion,
      }),
      'sessionCount': indicators.sessionCount,
      'retention': {for (final entry in indicators.retention.entries) entry.key.name: entry.value.name},
      'usage': queries.usage.retention(clock.now().toUtc()).toJson(),
      'adoption': queries.usage.adoption().map((feature) => feature.toJson()).toList(),
      'heatmaps': queries.insights
          .heatmapScreens()
          .map((screen) => _heatmapJson(queries.insights.heatmap(screen)))
          .toList(),
      'runs': [
        for (final run in queries.runs.all())
          if (runs.contains(run.id))
            {...run.toJson(), 'timeline': queries.runs.timeline(run.id).map((change) => change.toJson()).toList()},
      ],
      'sessions': sessions
          .map(
            (session) => {
              ...session.toJson(),
              'visits': queries.visits.ofSession(session.id).map((visit) => visit.toJson()).toList(),
              'interactions': queries.interactions
                  .ofSession(session.id)
                  .map((interaction) => interaction.toJson())
                  .toList(),
              'events': queries.events
                  .where(
                    query: EventQuery(session: session.id, order: EventOrder.oldestFirst),
                  )
                  .map((event) => event.toJson())
                  .toList(),
              'replay': queries.replays.replay(session.id).map((event) => event.toJson()).toList(),
            },
          )
          .toList(),
    });
  }

  /// The cells of [heatmap] that were tapped, each with its index, row
  /// after row from the top left, and its counts.
  static Map<String, Object?> _heatmapJson(TapHeatmap heatmap) => {
    'screen': heatmap.screen.value,
    'columns': heatmap.taps.columns,
    'rows': heatmap.taps.rows,
    'cells': [
      for (var cell = 0; cell < heatmap.taps.counts.length; cell++)
        if (heatmap.taps.counts[cell] > 0 || heatmap.deadTaps.counts[cell] > 0 || heatmap.rageTaps.counts[cell] > 0)
          {
            'cell': cell,
            'taps': heatmap.taps.counts[cell],
            'deadTaps': heatmap.deadTaps.counts[cell],
            'rageTaps': heatmap.rageTaps.counts[cell],
          },
    ],
  };
}
