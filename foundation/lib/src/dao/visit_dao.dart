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

import 'package:fiber_analytika/gen/database/tables.g.dart';
import 'package:fiber_analytika/src/columns/milliseconds_column.dart';
import 'package:fiber_analytika/src/dao/analytika_dao.dart';
import 'package:fiber_analytika/src/dao/visit_counters.dart';
import 'package:fiber_analytika/src/dao/visit_selection.dart';
import 'package:fiber_analytika/src/model/interaction_kind.dart';
import 'package:fiber_analytika/src/model/screen_arrival.dart';
import 'package:fiber_analytika/src/model/screen_exit.dart';
import 'package:fiber_analytika/src/model/screen_name.dart';
import 'package:fiber_analytika/src/model/screen_parameter.dart';
import 'package:fiber_analytika/src/model/screen_time.dart';
import 'package:fiber_analytika/src/model/scrollable_name.dart';
import 'package:fiber_analytika/src/model/section_name.dart';
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/sql/screen_frames.dart';
import 'package:fiber_analytika/src/sql/screen_kind_count.dart';
import 'package:fiber_analytika/src/sql/screen_totals.dart';
import 'package:fiber_analytika/src/sql/section_totals.dart';
import 'package:fiber_analytika/src/stored/json_object.dart';
import 'package:fiber_analytika/src/stored/screen_parameter_list.dart';
import 'package:fiber_analytika/src/stored/visit_id.dart';
import 'package:fiber_analytika/src/tables/context_row.dart';
import 'package:fiber_analytika/src/tables/scroll_row.dart';
import 'package:fiber_analytika/src/tables/section_row.dart';
import 'package:fiber_analytika/src/tables/visit_row.dart';
import 'package:fiber_database/fiber_database.dart';
import 'package:sqlite3/common.dart';

/// The reads and writes of the visits of screens: their rows, their
/// counters kept up to date, the depth of their scrollables and their
/// sections, and what the visits of each screen add up to.
///
/// The counters of the visit on top are written as they change, by a
/// hand-written statement measured faster than the typed update.
///
/// ```dart
/// final id = daos.visits.insert(
///   sessionId: session,
///   screen: const ScreenName('/cart'),
///   position: 0,
///   depth: 1,
///   arrival: ScreenArrival.push,
///   openedAt: DateTime.utc(2026, 11, 30),
///   context: daos.contexts.rowOf(const AnalytikaContext()),
///   isPingPong: false,
/// );
/// daos.visits.key(id).get()?.screen; // ScreenName('/cart')
/// ```
final class VisitDao extends AnalytikaDao {
  static const MillisecondsColumn _milliseconds = MillisecondsColumn();
  late final CommonPreparedStatement _writeCounters = prepare(
    'UPDATE ${tables.screenVisits.name} SET closed_at = ?, exit = ?, '
    'active_ms = ?, first_frame_ms = ?, max_scroll = ?, frames = ?, '
    'janky_frames = ?, worst_frame_us = ?, visible_ms = ?, '
    'first_interaction_ms = ?, taps = ?, dead_taps = ?, rage_taps = ?, '
    'fields_focused = ?, keyboard_shows = ?, snack_bars = ?, '
    'field_errors = ?, slow_frames = ?, sections_seen = ?, '
    'errors_shown = ?, stable_render_ms = ? WHERE id = ?',
  );

  /// The DAO of the visits of [tables].
  VisitDao(super.tables);

  /// Adds a visit of [screen] to the session [sessionId], and returns its
  /// id.
  VisitId insert({
    required SessionId sessionId,
    required ScreenName screen,
    required int position,
    required int depth,
    required ScreenArrival arrival,
    required DateTime openedAt,
    required ContextRow context,
    required bool isPingPong,
    Map<String, Object?>? arguments,
    List<ScreenParameter> parameters = const [],
  }) => tables.screenVisits
      .insert(
        VisitRowDraft(
          sessionId: sessionId,
          screen: screen,
          position: position,
          depth: depth,
          arguments: arguments == null ? null : JsonObject(arguments),
          arrival: arrival,
          openedAt: openedAt,
          context: context,
          parameters: parameters.isEmpty ? null : ScreenParameterList(parameters),
          isPingPong: isPingPong,
        ),
      )
      .orThrow()
      .id;

  /// Writes the counters of [visit], and how it ended at [closedAt] when
  /// [exit] is given.
  ///
  /// The statement is prepared once, at the first write, and reused: this
  /// runs at each tap, scroll and frame report of the screen on top.
  void writeCounters({required VisitCounters visit, ScreenExit? exit, DateTime? closedAt}) => _writeCounters.execute([
    closedAt?.microsecondsSinceEpoch,
    exit?.name,
    _milliseconds.toSql(visit.activeTime),
    _millisecondsOrNull(visit.firstFrame),
    visit.maxScrollPercent,
    visit.frames,
    visit.jankyFrames,
    visit.worstFrame?.inMicroseconds,
    _milliseconds.toSql(visit.visibleTime),
    _millisecondsOrNull(visit.firstInteraction),
    visit.taps,
    visit.deadTaps,
    visit.rageTaps,
    visit.fieldsFocused,
    visit.keyboardShows,
    visit.snackBars,
    visit.fieldErrors,
    visit.slowFrames,
    visit.sectionsSeen,
    visit.errorsShown,
    _millisecondsOrNull(visit.stableRender),
    visit.id.value,
  ]);

  /// Keeps [maxPercent] as the deepest scroll of [scrollable] in the visit
  /// [visitId], replacing the depth kept before.
  void saveScroll({required VisitId visitId, required ScrollableName scrollable, required int maxPercent}) =>
      tables.visitScrolls.save(ScrollRow(visitId: visitId, scrollable: scrollable, maxPercent: maxPercent)).orThrow();

  /// Keeps the section [name] of the visit [visitId] as it is now,
  /// replacing what was kept of it before.
  ///
  /// [firstVisibleAt], [seenAt] and [visibleTime] are on the visible clock
  /// of the visit; [order] is its rank among the sections seen, `null`
  /// until it is seen.
  void saveSection({
    required VisitId visitId,
    required SectionName name,
    required Duration firstVisibleAt,
    required Duration? seenAt,
    required Duration visibleTime,
    required int? order,
  }) => tables.visitSections
      .save(
        SectionRow(
          visitId: visitId,
          name: name,
          firstVisibleAt: firstVisibleAt,
          seenAt: seenAt,
          visibleTime: visibleTime,
          order: order,
        ),
      )
      .orThrow();

  /// The visits of the session [session], in their order: its path.
  ///
  /// ```dart
  /// daos.visits.session(session).get();
  /// ```
  ListSelection<VisitRow> session(SessionId session) =>
      ListSelection.of(tables.screenVisits.where((v) => v.sessionId.eq(session)).order(column: (v) => v.position));

  /// The visit [id], whose `get()` is `null` when no visit has it.
  ///
  /// ```dart
  /// daos.visits.key(id).get()?.screen;
  /// ```
  KeySelection<VisitRow> key(VisitId id) => KeySelection.of(tables.screenVisits.key(id));

  /// The visits [ids], in the order of their ids, with their scrolls and
  /// their sections.
  ///
  /// ```dart
  /// daos.visits.keys(ids).sections();
  /// ```
  VisitSelection keys(List<VisitId> ids) => VisitSelection(tables: tables, ids: ids);

  /// The visits of [screen] kept, in their order.
  ///
  /// ```dart
  /// daos.visits.screen(const ScreenName('/cart')).count();
  /// ```
  ListSelection<VisitRow> screen(ScreenName screen) =>
      ListSelection.of(tables.screenVisits.where((v) => v.screen.eq(screen)).order(column: (v) => v.id));

  /// The [count] latest visits, the latest first.
  List<VisitRow> latest(int count) =>
      tables.screenVisits.order(column: (v) => v.id, isDescending: true).limit(count).get();

  /// How many visits of [screen] ended each way, the visits still open
  /// left out.
  List<Group<ScreenExit?, int>> exitCounts(ScreenName screen) => tables.screenVisits
      .where(
        (v) => v
          ..screen.eq(screen)
          ..exit.isNotNull(),
      )
      .groupBy((v) => v.exit)
      .count()
      .get();

  /// What the visits of [screen] add up to, `null` when the statement
  /// gives no row.
  ScreenTotals? totals(ScreenName screen) => tables.visitSql.totals(screen);

  /// What each section of [screen] adds up to, the most seen first.
  List<SectionTotals> sectionTotals(ScreenName screen) => tables.visitSql.sections(screen);

  /// The frames of each screen visited, the screen with the most janky
  /// frames first.
  List<ScreenFrames> frames() => tables.visitSql.frames();

  /// How many interactions of [error] and of [retry] each screen had.
  List<ScreenKindCount> failures({required InteractionKind error, required InteractionKind retry}) =>
      tables.visitSql.failures(error: error, retry: retry);

  /// The [count] screens with the most active time, the most first.
  List<ScreenTime> topScreens(int count) => tables.usageSql.topScreens(count);

  /// The screen of every visit, by session, then in the order of the visits
  /// of each session: the paths of the sessions.
  List<Selected2<SessionId, ScreenName>> paths() => tables.screenVisits
      .order(column: (v) => v.sessionId)
      .order(column: (v) => v.position)
      .select2(first: (v) => v.sessionId, second: (v) => v.screen)
      .get();

  /// The session, the opening and the screen of each visit of [screens],
  /// in no order.
  List<Selected3<SessionId, DateTime, ScreenName>> openings(Iterable<ScreenName> screens) => tables.screenVisits
      .where((v) => v.screen.isIn(screens))
      .select3(first: (v) => v.sessionId, second: (v) => v.openedAt, third: (v) => v.screen)
      .get();

  static int? _millisecondsOrNull(Duration? duration) => duration == null ? null : _milliseconds.toSql(duration);
}
