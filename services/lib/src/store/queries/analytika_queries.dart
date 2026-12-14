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
import 'package:fiber_services_analytika/src/store/queries/event_queries.dart';
import 'package:fiber_services_analytika/src/store/queries/funnel_queries.dart';
import 'package:fiber_services_analytika/src/store/queries/indicator_queries.dart';
import 'package:fiber_services_analytika/src/store/queries/interaction_queries.dart';
import 'package:fiber_services_analytika/src/store/queries/journey_queries.dart';
import 'package:fiber_services_analytika/src/store/queries/replay_queries.dart';
import 'package:fiber_services_analytika/src/store/queries/run_queries.dart';
import 'package:fiber_services_analytika/src/store/queries/screen_insight_queries.dart';
import 'package:fiber_services_analytika/src/store/queries/session_queries.dart';
import 'package:fiber_services_analytika/src/store/queries/usage_queries.dart';
import 'package:fiber_services_analytika/src/store/queries/visit_queries.dart';
import 'package:meta/meta.dart';

/// The reads of the analytics, one object per family, each reading the
/// DAOs of the data layer and turning their rows into the models of the
/// reads.
///
/// ```dart
/// final sessions = queries.sessions.where(const SessionQuery(limit: 5));
/// final path = queries.visits.ofSession(sessions.first.id);
/// ```
@internal
final class AnalytikaQueries {
  /// The reads of the sessions.
  final SessionQueries sessions;

  /// The reads of the visits of screens and what they add up to.
  final VisitQueries visits;

  /// The reads of the interactions.
  final InteractionQueries interactions;

  /// The reads of the custom events.
  final EventQueries events;

  /// The read of the indicators of use.
  final IndicatorQueries indicators;

  /// The reads of the conversion of the funnels.
  final FunnelQueries funnels;

  /// The reads of the runs.
  final RunQueries runs;

  /// The reads of the paths of the sessions.
  final JourneyQueries journeys;

  /// The reads of the retention and the adoption.
  final UsageQueries usage;

  /// The reads of the exits, the frustration, the rendering and the
  /// heatmaps of the screens.
  final ScreenInsightQueries insights;

  /// The reads of the replays and the breadcrumbs.
  final ReplayQueries replays;

  /// The reads of [daos].
  AnalytikaQueries(AnalytikaDaos daos)
    : sessions = SessionQueries(daos),
      visits = VisitQueries(daos),
      interactions = InteractionQueries(daos),
      events = EventQueries(daos),
      indicators = IndicatorQueries(daos),
      funnels = FunnelQueries(daos),
      runs = RunQueries(daos),
      journeys = JourneyQueries(daos),
      usage = UsageQueries(daos),
      insights = ScreenInsightQueries(daos),
      replays = ReplayQueries(daos);
}
