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
import 'package:fiber_analytika/src/columns/run_app_column.dart';
import 'package:fiber_analytika/src/columns/run_device_column.dart';
import 'package:fiber_analytika/src/columns/run_start_column.dart';
import 'package:fiber_analytika/src/model/run/analytika_run_ending.dart';
import 'package:fiber_analytika/src/model/run/analytika_run_id.dart';
import 'package:fiber_analytika/src/model/run/run_app.dart';
import 'package:fiber_analytika/src/model/run/run_device.dart';
import 'package:fiber_analytika/src/model/run/run_start.dart';
import 'package:fiber_database/fiber_database.dart';

/// One run, from a launch to the end of the process: a row of
/// `analytika_runs`, with its totals kept up to date.
@Table(name: 'runs')
final class RunRow {
  /// The key the database gave it.
  @PrimaryKey.rowId()
  final AnalytikaRunId id;

  /// When it started.
  final DateTime startedAt;

  /// When it ended, `null` while it runs.
  final DateTime? endedAt;

  /// How it ended.
  final AnalytikaRunEnding ending;

  /// The last time it was written, where a run the system stopped ends.
  final DateTime lastSeenAt;

  /// Whether the app was in the foreground at [lastSeenAt].
  final bool isForeground;

  /// The app, as JSON.
  @Convert(RunAppColumn())
  final RunApp app;

  /// The device, as JSON.
  @Convert(RunDeviceColumn())
  final RunDevice device;

  /// How it started, as JSON.
  @Convert(RunStartColumn())
  final RunStart start;

  /// How long the app was in the foreground.
  @Convert(MillisecondsColumn())
  @Default.stored(0)
  @ColumnName('active_ms')
  final Duration activeTime;

  /// The points of battery used while not charging.
  final int batteryConsumed;

  /// How long the device was charging.
  @Convert(MillisecondsColumn())
  @Default.stored(0)
  @ColumnName('charging_ms')
  final Duration chargingTime;

  /// How many times the network changed.
  final int networkChanges;

  /// How long the device was offline.
  @Convert(MillisecondsColumn())
  @Default.stored(0)
  @ColumnName('offline_ms')
  final Duration offlineTime;

  /// How many times the app went to the background or came back.
  final int lifecycleSwitches;

  /// The row of a run.
  const RunRow({
    required this.id,
    required this.startedAt,
    required this.ending,
    required this.lastSeenAt,
    required this.app,
    required this.device,
    required this.start,
    this.endedAt,
    this.isForeground = true,
    this.activeTime = Duration.zero,
    this.batteryConsumed = 0,
    this.chargingTime = Duration.zero,
    this.networkChanges = 0,
    this.offlineTime = Duration.zero,
    this.lifecycleSwitches = 0,
  });
}
