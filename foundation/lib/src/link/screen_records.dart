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

import 'package:fiber_analytika/src/dao/visit_counters.dart';
import 'package:fiber_analytika/src/model/adoption/feature_kind.dart';
import 'package:fiber_analytika/src/model/adoption/feature_name.dart';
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

/// Every write the screens of the app make, and nothing that reads or
/// deletes: the visits and their counters, scrolls and sections, the
/// interactions, the cells of the heatmaps, the uses of the features, the
/// steps of the replays, and the end of the session the visits belong to.
///
/// The services open the database and hand one to the app through
/// `AnalytikaLink.open`, so the app records its screens without opening
/// the database nor being able to read what was recorded. Each write tells
/// the reads of the services that follow its table, as the services' own
/// writes do.
///
/// ```dart
/// final records = AnalytikaLink.records!;
/// final visit = records.insertVisit(
///   sessionId: session.id,
///   screen: const ScreenName('/cart'),
///   position: 1,
///   depth: 1,
///   arrival: ScreenArrival.push,
///   openedAt: now,
///   isPingPong: false,
/// );
/// ```
abstract interface class ScreenRecords {
  /// Runs [write] in one transaction, so that its rows are one commit.
  void inTransaction(void Function() write);

  /// Writes the visit of [screen] in the session [sessionId], with the
  /// setup of the device now, and returns its id.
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
  });

  /// Writes the counters of [visit], and its end as [exit] at [closedAt]
  /// when it closes; the reads that follow the visits hear of it unless
  /// [isNotifying] is `false`.
  void writeVisit({required VisitCounters visit, ScreenExit? exit, DateTime? closedAt, bool isNotifying = true});

  /// Keeps [maxPercent] as the deepest scroll of [scrollable] in the visit
  /// [visitId].
  void saveScroll({required VisitId visitId, required ScrollableName scrollable, required int maxPercent});

  /// Keeps what the section [name] of the visit [visitId] showed so far.
  void saveSection({
    required VisitId visitId,
    required SectionName name,
    required Duration firstVisibleAt,
    required Duration? seenAt,
    required Duration visibleTime,
    required int? order,
  });

  /// Writes [draft], made at [at], to the session [sessionId] and the
  /// visit [visitId].
  void insertInteraction({
    required SessionId sessionId,
    required VisitId? visitId,
    required DateTime at,
    required InteractionDraft draft,
  });

  /// Moves the end of the session [id] to [endedAt] with [activeTime], as
  /// a visit of it closes.
  void touchSession({required SessionId id, required DateTime endedAt, required Duration activeTime});

  /// Counts a tap of [kind] at [x], [y] in the heatmap of [screen].
  void countInHeatmap({
    required ScreenName screen,
    required InteractionKind kind,
    required double x,
    required double y,
  });

  /// Counts a use of the feature [name] of [kind] at [at] in the session
  /// [sessionId].
  void countFeature({
    required FeatureKind kind,
    required FeatureName name,
    required DateTime at,
    required SessionId sessionId,
  });

  /// Writes one step of the replay of the session [sessionId].
  void insertReplay({
    required SessionId sessionId,
    required DateTime at,
    required ReplayKind kind,
    String? name,
    int? amount,
  });
}
