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

import 'package:fiber_analytika/src/model/run/analytika_run_id.dart';
import 'package:fiber_analytika/src/tables/run_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// One change of the device or of the app during a run: a row of
/// `analytika_run_changes`, deleted with its run, read back by
/// `RunChange.fromStored`.
@Table(
  name: 'run_changes',
  indexes: [
    Index(['runId', 'id']),
  ],
)
final class RunChangeRow {
  /// The key the database gave it, in the order of the changes.
  @PrimaryKey.rowId()
  final int id;

  /// The run it happened in.
  @References(table: RunRow, onDelete: OnChange.cascade)
  final AnalytikaRunId runId;

  /// When it happened.
  final DateTime at;

  /// The name of its kind, `RunChange.storedKind`.
  final String kind;

  /// Its value as text, `RunChange.storedValue`.
  final String value;

  /// The row of a change.
  const RunChangeRow({
    required this.id,
    required this.runId,
    required this.at,
    required this.kind,
    required this.value,
  });
}
