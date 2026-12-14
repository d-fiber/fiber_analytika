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

import 'package:fiber_analytika/src/columns/milliseconds_column.dart';
import 'package:fiber_analytika/src/model/analytika_build_mode.dart';
import 'package:fiber_analytika/src/model/entry_source.dart';
import 'package:fiber_analytika/src/model/run/analytika_run_id.dart';
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/tables/context_row.dart';
import 'package:fiber_analytika/src/tables/run_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// One session: a row of `analytika_sessions`, read back with the setup
/// of the device it started in.
///
/// Deleting a session deletes its visits, interactions, events and steps
/// of replay; deleting its run leaves it without one.
@Table(name: 'sessions')
final class SessionRow {
  /// The key the database gave it.
  @PrimaryKey.rowId()
  final SessionId id;

  /// The number of the session since the first launch, from 1.
  final int number;

  /// When it started.
  final DateTime startedAt;

  /// When it was last in use, `null` until its first write.
  final DateTime? endedAt;

  /// How long the app was in the foreground during the session.
  @Convert(MillisecondsColumn())
  @Default.stored(0)
  @ColumnName('active_ms')
  final Duration activeTime;

  /// How the user came into the session.
  final EntrySource entrySource;

  /// The time from the launch to the first frame, for a cold start.
  @Convert(MillisecondsColumn())
  @ColumnName('cold_start_ms')
  final Duration? coldStart;

  /// The time since the end of the session before, `null` for the first.
  @Convert(MillisecondsColumn())
  @ColumnName('since_previous_ms')
  final Duration? sincePrevious;

  /// The version of the app, once the system gave it.
  final String? appVersion;

  /// How the app was built.
  final AnalytikaBuildMode buildMode;

  /// The setup of the device it started in.
  final ContextRow? context;

  /// The run it belongs to, `null` once that run is deleted.
  @References(table: RunRow, onDelete: OnChange.setNull)
  @Indexed()
  final AnalytikaRunId? runId;

  /// The row of a session.
  const SessionRow({
    required this.id,
    required this.number,
    required this.startedAt,
    required this.entrySource,
    required this.buildMode,
    this.endedAt,
    this.activeTime = Duration.zero,
    this.coldStart,
    this.sincePrevious,
    this.appVersion,
    this.context,
    this.runId,
  });
}
