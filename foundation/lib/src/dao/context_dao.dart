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
import 'package:fiber_analytika/src/dao/analytika_dao.dart';
import 'package:fiber_analytika/src/model/analytika_context.dart';
import 'package:fiber_analytika/src/tables/context_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// The reads and writes of the setups of the device, one row per distinct
/// setup, which the sessions and the visits point to.
///
/// ```dart
/// final row = daos.contexts.rowOf(const AnalytikaContext(locale: 'fr-FR'));
/// daos.contexts.unused.delete();
/// ```
final class ContextDao extends AnalytikaDao {
  ContextRow? _last;

  /// The DAO of the contexts of [tables].
  ContextDao(super.tables);

  /// The contexts no session nor visit uses.
  ///
  /// Its `delete()` also forgets the row kept by [rowOf], which may be one
  /// of them.
  ListSelection<ContextRow> get unused => _UnusedContexts(this);

  /// The row of [context], added when no row has it yet.
  ///
  /// The last row is kept in memory: the setup of the device rarely
  /// changes between two screens, so most visits reuse it without encoding
  /// the context nor running a query.
  ContextRow rowOf(AnalytikaContext context) {
    final last = _last;
    if (last != null && last.context == context) return last;
    return _last = tables.contexts.unique((c) => [c.context]).save(ContextRowDraft(context)).orThrow();
  }

  ListSelection<ContextRow> _unusedRows() => ListSelection.of(tables.contexts.keys(tables.cleanupSql.unusedContexts()));
}

final class _UnusedContexts extends ListSelection<ContextRow> {
  final ContextDao _dao;

  const _UnusedContexts(this._dao);

  ListSelection<ContextRow> get _rows => _dao._unusedRows();

  @override
  List<ContextRow> get() => _rows.get();

  @override
  Stream<List<ContextRow>> stream() => _rows.stream();

  @override
  int count() => _rows.count();

  @override
  bool exists() => _rows.exists();

  @override
  void delete() {
    _dao._last = null;
    _rows.delete();
  }
}
