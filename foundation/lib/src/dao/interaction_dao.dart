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

import 'package:fiber_analytika/src/columns/interaction_detail_column.dart';
import 'package:fiber_analytika/src/dao/analytika_dao.dart';
import 'package:fiber_analytika/src/dao/interaction_selection.dart';
import 'package:fiber_analytika/src/model/interaction_kind.dart';
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/model/target_source.dart';
import 'package:fiber_analytika/src/stored/interaction_draft.dart';
import 'package:fiber_analytika/src/stored/visit_id.dart';
import 'package:fiber_analytika/src/tables/interaction_row.dart';
import 'package:fiber_analytika/src/views/tap_line.dart';
import 'package:fiber_database/fiber_database.dart';
import 'package:sqlite3/common.dart';

/// The reads and writes of `analytika_interactions`: the taps, the fields,
/// the forms, the overlays and the other interactions of the user.
///
/// An interaction is written at the pace of the fingers of the user, by a
/// hand-written statement, measured faster than the typed insert.
///
/// ```dart
/// daos.interactions.insert(
///   sessionId: session,
///   visitId: visit,
///   at: DateTime.utc(2026, 11, 30),
///   draft: const InteractionDraft(kind: InteractionKind.tap, x: 0.5, y: 0.9),
/// );
/// ```
final class InteractionDao extends AnalytikaDao {
  late final CommonPreparedStatement _insert = prepare(
    'INSERT INTO ${tables.interactions.name} (session_id, visit_id, '
    'at, kind, target, target_source, x, y, amount, detail) '
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
  );

  /// The DAO of the interactions of [tables].
  InteractionDao(super.tables);

  /// Adds [draft] to the session [sessionId], during the visit [visitId].
  void insert({
    required SessionId sessionId,
    required VisitId? visitId,
    required DateTime at,
    required InteractionDraft draft,
  }) {
    final target = draft.target;
    final detail = draft.detail;
    _insert.execute([
      sessionId.value,
      visitId?.value,
      at.microsecondsSinceEpoch,
      draft.kind.name,
      target?.label,
      target?.source.name,
      draft.x,
      draft.y,
      draft.amount,
      if (detail == null) null else const InteractionDetailColumn().toSql(detail),
    ]);
  }

  /// The interactions of the session [session], in their order.
  ///
  /// ```dart
  /// daos.interactions.session(session).lines(); // each with its screen
  /// ```
  InteractionSelection session(SessionId session) => InteractionSelection(tables: tables, session: session);

  /// The interactions of [kinds] in the session [session], in their order.
  ///
  /// ```dart
  /// daos.interactions.kinds(session: session, kinds: InteractionKind.taps).get();
  /// ```
  ListSelection<InteractionRow> kinds({required SessionId session, required List<InteractionKind> kinds}) =>
      ListSelection.of(
        tables.interactions
            .where(
              (i) => i
                ..sessionId.eq(session)
                ..kind.isIn(kinds),
            )
            .order(column: (i) => i.id),
      );

  /// The interactions of [kind] kept, in their order.
  ///
  /// ```dart
  /// daos.interactions.kind(InteractionKind.rageTap).count();
  /// ```
  ListSelection<InteractionRow> kind(InteractionKind kind) =>
      ListSelection.of(tables.interactions.where((i) => i.kind.eq(kind)).order(column: (i) => i.id));

  /// The [count] latest taps, the latest first, each with the screen of its
  /// visit.
  List<TapLine> latestTaps(int count) =>
      tables.tapLines.order(column: (t) => t.id, isDescending: true).limit(count).get();

  /// How many taps each widget named by an id had, by the label of its
  /// target, in no order.
  List<Group<String?, int>> tapCounts() => tables.interactions
      .where(
        (i) => i
          ..targetSource.eq(TargetSource.id)
          ..kind.isIn(InteractionKind.taps),
      )
      .groupBy((i) => i.target)
      .count()
      .get();

  /// The session, the time and the target of each tap on a widget named by
  /// one of the ids [targets], in no order.
  List<Selected3<SessionId, DateTime, String?>> tapsOn(Iterable<String> targets) => tables.interactions
      .where(
        (i) => i
          ..targetSource.eq(TargetSource.id)
          ..kind.isIn(InteractionKind.taps)
          ..target.isIn(targets),
      )
      .select3(first: (i) => i.sessionId, second: (i) => i.at, third: (i) => i.target)
      .get();
}
