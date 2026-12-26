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
import 'package:fiber_analytika/src/model/run/analytika_run_id.dart';
import 'package:fiber_analytika/src/tables/run_change_row.dart';
import 'package:fiber_analytika/src/tables/run_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// The run of one id, and its changes.
///
/// Building it runs nothing: each operation runs its query again.
///
/// ```dart
/// final run = daos.runs.key(id);
/// run.get()?.ending;
/// run.changes();
/// ```
final class RunAtKey extends KeySelection<RunRow> {
  final AnalytikaTables _tables;
  final AnalytikaRunId _id;

  /// The run `id` of `tables`.
  const RunAtKey({required this._tables, required this._id});

  KeySelection<RunRow> get _row => KeySelection.of(_tables.runs.key(_id));

  @override
  RunRow? get() => _row.get();

  @override
  RunRow require() => _row.require();

  @override
  Stream<RunRow?> stream() => _row.stream();

  @override
  int count() => _row.count();

  @override
  bool exists() => _row.exists();

  /// Deletes the run, with its changes.
  @override
  void delete() => _row.delete();

  /// The changes of the run, in their order: those of the stored [kind]
  /// when it is given, from [from] and up to [to] when they are given.
  List<RunChangeRow> changes({String? kind, DateTime? from, DateTime? to}) => _tables.runChanges
      .where((c) {
        c.runId.eq(_id);
        if (kind != null) {
          c.kind.eq(kind);
        }
        if (from != null) {
          c.at.gte(from);
        }
        if (to != null) {
          c.at.lte(to);
        }
        return c;
      })
      .order(column: (c) => c.id)
      .get();
}
