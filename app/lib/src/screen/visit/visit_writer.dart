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

import 'package:fiber_analytika/recording.dart';
import 'package:fiber_app_analytika/src/screen/section/live_section.dart';
import 'package:fiber_app_analytika/src/screen/visit/live_visit.dart';
import 'package:meta/meta.dart';

/// The writes of the visits of screens through the records the services
/// hand to the app: their rows,
/// their counters kept up to date, and the depth of their scrollables and
/// their sections.
///
/// The counters of the visit on top are written as they change, read
/// straight from the [LiveVisit] by the DAO, so a write copies nothing.
/// The scroll is written at most once per frame.
@internal
final class VisitWriter {
  final ScreenRecords _records;

  /// A writer through [records].
  VisitWriter(ScreenRecords records) : _records = records;

  /// Writes the visit of [screen] in the session [sessionId], and returns
  /// its id.
  VisitId insert({
    required SessionId sessionId,
    required ScreenName screen,
    required int position,
    required int depth,
    required ScreenArrival arrival,
    required DateTime openedAt,
    required bool isPingPong,
    Map<String, Object?>? arguments,
    List<ScreenParameter> parameters = const [],
  }) => _records.insertVisit(
    sessionId: sessionId,
    screen: screen,
    position: position,
    depth: depth,
    arrival: arrival,
    openedAt: openedAt,
    isPingPong: isPingPong,
    arguments: arguments,
    parameters: parameters,
  );

  /// Writes the counters of [visit], and its end as [exit] at [closedAt]
  /// when it closes, telling the reads of the visits unless [isNotifying] is
  /// `false`.
  void write({required LiveVisit visit, ScreenExit? exit, DateTime? closedAt, bool isNotifying = true}) =>
      _records.writeVisit(visit: visit, exit: exit, closedAt: closedAt, isNotifying: isNotifying);

  /// Writes the scrolls of [visit] that grew since they were last written.
  void writeScrolls(LiveVisit visit) {
    for (final scrollable in visit.unwrittenScrolls) {
      if (visit.scrolls[scrollable] case final maxPercent?) {
        _records.saveScroll(visitId: visit.id, scrollable: scrollable, maxPercent: maxPercent);
      }
    }
    visit.unwrittenScrolls.clear();
  }

  /// Writes what [sections] of [visit] showed until [now], the time
  /// visible of the visit.
  void writeSections({required LiveVisit visit, required Iterable<LiveSection> sections, required Duration now}) {
    for (final section in sections) {
      _records.saveSection(
        visitId: visit.id,
        name: section.name,
        firstVisibleAt: section.firstVisibleAt,
        seenAt: section.seenAt,
        visibleTime: section.visibleTimeAt(now),
        order: section.order,
      );
    }
  }
}
