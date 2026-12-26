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
import 'package:fiber_parity/fiber_parity.dart';
import 'package:flutter/foundation.dart';

/// The totals of a run, up to date while the run goes on.
///
/// The battery consumed counts only the drops of the level while the
/// device was neither charging nor full: a drop of one point adds one, a
/// rise while charging takes nothing away, and the time on the charger
/// adds nothing.
@immutable
final class RunTotals with Parity {
  /// The totals of a run that just started.
  static const RunTotals zero = RunTotals(
    duration: Duration.zero,
    activeTime: Duration.zero,
    batteryConsumed: 0,
    chargingTime: Duration.zero,
    networkChanges: 0,
    offlineTime: Duration.zero,
    lifecycleSwitches: 0,
  );

  /// How long the run lasted, from its start to its end or to now.
  final Duration duration;

  /// How long the app was in the foreground during the run.
  final Duration activeTime;

  /// The points of battery the run consumed while the device was on
  /// battery, from 0 to 100.
  final int batteryConsumed;

  /// How long the device was plugged in, charging or full, during the run.
  final Duration chargingTime;

  /// How many times the kind of network or its access to the internet
  /// changed after the first report.
  final int networkChanges;

  /// How long the internet did not answer during the run.
  final Duration offlineTime;

  /// How many times the app went to the background or came back.
  final int lifecycleSwitches;

  /// The totals of a run.
  const RunTotals({
    required this.duration,
    required this.activeTime,
    required this.batteryConsumed,
    required this.chargingTime,
    required this.networkChanges,
    required this.offlineTime,
    required this.lifecycleSwitches,
  });

  /// How long the device ran on battery: [duration] without
  /// [chargingTime].
  Duration get batteryTime {
    final time = duration - chargingTime;
    return time.isNegative ? Duration.zero : time;
  }

  /// The totals as JSON.
  Map<String, Object?> toJson() => withoutNulls({
    'durationMs': duration.inMilliseconds,
    'activeMs': activeTime.inMilliseconds,
    'batteryConsumed': batteryConsumed,
    'chargingMs': chargingTime.inMilliseconds,
    'networkChanges': networkChanges,
    'offlineMs': offlineTime.inMilliseconds,
    'lifecycleSwitches': lifecycleSwitches,
  });

  @override
  void props(ParityProps props) => props
    ..value(name: 'duration', value: duration)
    ..value(name: 'activeTime', value: activeTime)
    ..value(name: 'batteryConsumed', value: batteryConsumed)
    ..value(name: 'chargingTime', value: chargingTime)
    ..value(name: 'networkChanges', value: networkChanges)
    ..value(name: 'offlineTime', value: offlineTime)
    ..value(name: 'lifecycleSwitches', value: lifecycleSwitches);
}
