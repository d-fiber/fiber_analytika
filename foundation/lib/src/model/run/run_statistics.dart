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

import 'package:fiber_parity/fiber_parity.dart';
import 'package:flutter/foundation.dart';

/// What the runs kept say about the battery and the network, the current
/// run counted up to now.
@immutable
final class RunStatistics with Parity {
  /// How many runs were read.
  final int runs;

  /// How long they lasted together.
  final Duration totalDuration;

  /// How long the app was in the foreground over all of them.
  final Duration totalActiveTime;

  /// How long the internet did not answer over all of them.
  final Duration totalOfflineTime;

  /// The points of battery consumed on battery over all of them.
  final int batteryConsumed;

  /// How long the device ran on battery over the runs that knew its
  /// battery, the time on the charger left out.
  final Duration batteryTime;

  /// The statistics of [runs] runs.
  const RunStatistics({
    required this.runs,
    required this.totalDuration,
    required this.totalActiveTime,
    required this.totalOfflineTime,
    required this.batteryConsumed,
    required this.batteryTime,
  });

  /// The points of battery the app consumed per hour on battery, `null`
  /// before any time on battery was recorded.
  double? get batteryPerHour => batteryTime <= Duration.zero
      ? null
      : batteryConsumed / (batteryTime.inMicroseconds / Duration.microsecondsPerHour);

  /// The share of the time without internet, from 0 to 1, 0 without runs.
  double get offlineShare =>
      totalDuration <= Duration.zero ? 0 : totalOfflineTime.inMicroseconds / totalDuration.inMicroseconds;

  @override
  void props(ParityProps props) => props
    ..value(name: 'runs', value: runs)
    ..value(name: 'totalDuration', value: totalDuration)
    ..value(name: 'totalActiveTime', value: totalActiveTime)
    ..value(name: 'totalOfflineTime', value: totalOfflineTime)
    ..value(name: 'batteryConsumed', value: batteryConsumed)
    ..value(name: 'batteryTime', value: batteryTime);
}
