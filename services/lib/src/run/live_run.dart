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

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:meta/meta.dart';

/// The run being recorded: its row, its start, and the totals counted in
/// memory, written with each change.
@internal
final class LiveRun {
  /// The id of its row.
  final AnalytikaRunId id;

  /// When it started, in UTC.
  final DateTime startedAt;

  /// What the device was doing when it started, filled by the first
  /// reports.
  RunStart start;

  /// The time the app was in the foreground.
  final ActiveClock active;

  /// The time the device was plugged in.
  final ActiveClock charging;

  /// The time the internet did not answer.
  final ActiveClock offline;

  /// The points of battery consumed on battery.
  int batteryConsumed = 0;

  /// The changes of network after the first report.
  int networkChanges = 0;

  /// The trips to the background and back.
  int lifecycleSwitches = 0;

  /// The run of the row [id], started at [startedAt] as [start] describes
  /// it.
  LiveRun({
    required this.id,
    required this.startedAt,
    required this.start,
    required bool isForeground,
    required bool isCharging,
    required bool isOffline,
  }) : active = ActiveClock(isForeground),
       charging = ActiveClock(isCharging),
       offline = ActiveClock(isOffline);

  /// The totals at [now].
  RunTotals totalsAt(DateTime now) {
    final duration = now.difference(startedAt);
    return RunTotals(
      duration: duration.isNegative ? Duration.zero : duration,
      activeTime: active.elapsed,
      batteryConsumed: batteryConsumed,
      chargingTime: charging.elapsed,
      networkChanges: networkChanges,
      offlineTime: offline.elapsed,
      lifecycleSwitches: lifecycleSwitches,
    );
  }
}
