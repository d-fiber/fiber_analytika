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
import 'package:fiber_services_analytika/src/model/usage/retention_day.dart';
import 'package:fiber_services_analytika/src/model/usage/retention_status.dart';
import 'package:flutter/foundation.dart';

/// The indicators of use computed from the database, read with
/// `Analytika.reports.indicators`.
///
/// They cover the sessions kept by the retention, except [sessionCount],
/// [firstLaunchAt], [firstVersion] and [retention], which the analytics
/// keep apart so that they outlive it.
@immutable
final class AnalytikaIndicators with Parity {
  /// How many sessions started since the first launch.
  final int sessionCount;

  /// How many calendar days of the device had at least one session.
  final int activeDays;

  /// When the app was first launched with the analytics on, in UTC.
  final DateTime? firstLaunchAt;

  /// The version of the app at its first launch.
  final String? firstVersion;

  /// The version of the app in the latest session.
  final String? currentVersion;

  /// Whether the user came back on each [RetentionDay].
  final Map<RetentionDay, RetentionStatus> retention;

  /// The average active time of a session.
  final Duration? averageActiveTime;

  /// How many times each custom event was tracked, the most frequent
  /// first.
  final Map<AnalytikaEventName, int> eventCounts;

  /// How many times each tracked widget was tapped, the most tapped
  /// first.
  final Map<AnalytikaId, int> tapCounts;

  /// The screens the sessions ended on, the most frequent first, up to 5.
  final List<ScreenCount> topExitScreens;

  /// The screens with the most active time, the first one first, up to 5.
  final List<ScreenTime> topScreens;

  /// How many bursts of rage taps were recorded.
  final int rageTaps;

  /// How many taps landed on nothing interactive.
  final int deadTaps;

  /// The indicators as computed.
  const AnalytikaIndicators({
    required this.sessionCount,
    required this.activeDays,
    required this.retention,
    required this.eventCounts,
    required this.tapCounts,
    required this.topExitScreens,
    required this.topScreens,
    required this.rageTaps,
    required this.deadTaps,
    this.firstLaunchAt,
    this.firstVersion,
    this.currentVersion,
    this.averageActiveTime,
  });

  @override
  void props(ParityProps props) => props
    ..value(name: 'sessionCount', value: sessionCount)
    ..value(name: 'activeDays', value: activeDays)
    ..value(name: 'firstLaunchAt', value: firstLaunchAt)
    ..value(name: 'firstVersion', value: firstVersion)
    ..value(name: 'currentVersion', value: currentVersion)
    ..value(name: 'retention', value: retention)
    ..value(name: 'averageActiveTime', value: averageActiveTime)
    ..value(name: 'eventCounts', value: eventCounts)
    ..value(name: 'tapCounts', value: tapCounts)
    ..value(name: 'topExitScreens', value: topExitScreens)
    ..value(name: 'topScreens', value: topScreens)
    ..value(name: 'rageTaps', value: rageTaps)
    ..value(name: 'deadTaps', value: deadTaps);
}
