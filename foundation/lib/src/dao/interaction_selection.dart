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
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/tables/interaction_row.dart';
import 'package:fiber_analytika/src/views/interaction_line.dart';
import 'package:fiber_database/fiber_database.dart';

/// The interactions of one session, in their order.
///
/// Building it runs nothing: each operation runs its query again.
///
/// ```dart
/// final interactions = daos.interactions.session(session);
/// interactions.count();
/// interactions.lines().first.screen;
/// ```
final class InteractionSelection extends ListSelection<InteractionRow> {
  final AnalytikaTables _tables;
  final SessionId _session;

  /// The interactions of the session `session` in `tables`.
  const InteractionSelection({required this._tables, required this._session});

  ListSelection<InteractionRow> get _rows =>
      ListSelection.of(_tables.interactions.where((i) => i.sessionId.eq(_session)).order(column: (i) => i.id));

  @override
  List<InteractionRow> get() => _rows.get();

  @override
  Stream<List<InteractionRow>> stream() => _rows.stream();

  @override
  int count() => _rows.count();

  @override
  bool exists() => _rows.exists();

  @override
  void delete() => _rows.delete();

  /// The interactions, in their order, each with the screen of its visit.
  List<InteractionLine> lines() =>
      _tables.interactionLines.where((i) => i.sessionId.eq(_session)).order(column: (i) => i.id).get();
}
