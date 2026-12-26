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
import 'package:fiber_analytika/src/stored/visit_id.dart';
import 'package:fiber_analytika/src/tables/scroll_row.dart';
import 'package:fiber_analytika/src/tables/section_row.dart';
import 'package:fiber_analytika/src/tables/visit_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// The visits of a list of ids, in the order of their ids, with the depths
/// of their scrollables and their sections.
///
/// Building it runs nothing: each operation runs its query again.
///
/// ```dart
/// final visits = daos.visits.keys(ids);
/// visits.scrolls();
/// visits.sections();
/// ```
final class VisitSelection extends ListSelection<VisitRow> {
  final AnalytikaTables _tables;
  final List<VisitId> _ids;

  /// The visits `ids` of `tables`.
  const VisitSelection({required this._tables, required this._ids});

  ListSelection<VisitRow> get _rows => ListSelection.of(_tables.screenVisits.keys(_ids).order(column: (v) => v.id));

  @override
  List<VisitRow> get() => _rows.get();

  @override
  Stream<List<VisitRow>> stream() => _rows.stream();

  @override
  int count() => _rows.count();

  @override
  bool exists() => _rows.exists();

  /// Deletes the visits, with their scrolls and their sections.
  @override
  void delete() => _rows.delete();

  /// The depths of the scrollables of the visits, by scrollable.
  List<ScrollRow> scrolls() =>
      _tables.visitScrolls.where((s) => s.visitId.isIn(_ids)).order(column: (s) => s.scrollable).get();

  /// The sections of the visits, in the order they first showed, then by
  /// name.
  List<SectionRow> sections() => _tables.visitSections
      .where((s) => s.visitId.isIn(_ids))
      .order(column: (s) => s.firstVisibleAt)
      .order(column: (s) => s.name)
      .get();
}
