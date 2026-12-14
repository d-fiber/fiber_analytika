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

import 'package:fiber_analytika/src/model/device/analytika_network_kind.dart';
import 'package:fiber_analytika/src/model/device/analytika_thermal_state.dart';
import 'package:fiber_analytika/src/model/json_read.dart';
import 'package:flutter/foundation.dart';

/// What the device was doing when a run started: the clock, the battery,
/// the heat and the network.
///
/// A value the system had not reported yet when the run started is filled
/// by its first report.
@immutable
final class RunStart {
  /// The time on the clock of the device when the run started, without its
  /// time zone.
  final DateTime localTime;

  /// How far the clock of the device was ahead of UTC.
  final Duration utcOffset;

  /// The charge of the battery, from 0 to 100, `null` without a battery or
  /// when the system does not tell it.
  final int? batteryLevel;

  /// Whether the device was plugged in, charging or full.
  final bool? isCharging;

  /// Whether the power saving mode of the system was on.
  final bool? isPowerSaving;

  /// How hot the system rated the device, on Android and iOS.
  final AnalytikaThermalState? thermal;

  /// The kind of network the device used.
  final AnalytikaNetworkKind? network;

  /// Whether the internet answered.
  final bool? isOnline;

  /// A start at [localTime], [utcOffset] ahead of UTC, the rest `null`
  /// when unknown.
  const RunStart({
    required this.localTime,
    required this.utcOffset,
    this.batteryLevel,
    this.isCharging,
    this.isPowerSaving,
    this.thermal,
    this.network,
    this.isOnline,
  });

  /// The start read back from [json], as written by [toJson].
  factory RunStart.fromJson(Map<String, Object?> json) => RunStart(
    localTime: DateTime.tryParse(stringOf(json['localTime']) ?? '') ?? DateTime.fromMicrosecondsSinceEpoch(0),
    utcOffset: Duration(minutes: intOf(json['utcOffsetMinutes']) ?? 0),
    batteryLevel: intOf(json['batteryLevel']),
    isCharging: boolOf(json['isCharging']),
    isPowerSaving: boolOf(json['isPowerSaving']),
    thermal: enumNamed(values: AnalytikaThermalState.values, name: json['thermal']),
    network: enumNamed(values: AnalytikaNetworkKind.values, name: json['network']),
    isOnline: boolOf(json['isOnline']),
  );

  /// This start with the battery at [level], plugged in when
  /// [isCharging], in power saving when [isPowerSaving], for each value it
  /// does not know yet.
  ///
  /// ```dart
  /// start.withBattery(level: 80, isCharging: true, isPowerSaving: false);
  /// ```
  RunStart withBattery({required int? level, required bool isCharging, required bool isPowerSaving}) => _copyWith(
    batteryLevel: batteryLevel ?? level,
    isCharging: this.isCharging ?? isCharging,
    isPowerSaving: this.isPowerSaving ?? isPowerSaving,
  );

  /// This start on a network of [kind], online when [isOnline], for each
  /// value it does not know yet.
  ///
  /// ```dart
  /// start.withNetwork(kind: AnalytikaNetworkKind.wifi, isOnline: true);
  /// ```
  RunStart withNetwork({required AnalytikaNetworkKind? kind, required bool isOnline}) =>
      _copyWith(network: network ?? kind, isOnline: this.isOnline ?? isOnline);

  /// This start with [thermal] when it does not know one yet.
  RunStart withThermal(AnalytikaThermalState thermal) => _copyWith(thermal: this.thermal ?? thermal);

  RunStart _copyWith({
    int? batteryLevel,
    bool? isCharging,
    bool? isPowerSaving,
    AnalytikaThermalState? thermal,
    AnalytikaNetworkKind? network,
    bool? isOnline,
  }) => RunStart(
    localTime: localTime,
    utcOffset: utcOffset,
    batteryLevel: batteryLevel ?? this.batteryLevel,
    isCharging: isCharging ?? this.isCharging,
    isPowerSaving: isPowerSaving ?? this.isPowerSaving,
    thermal: thermal ?? this.thermal,
    network: network ?? this.network,
    isOnline: isOnline ?? this.isOnline,
  );

  /// The start as JSON, without the values that are not known.
  Map<String, Object?> toJson() => withoutNulls({
    'localTime': _localText(localTime),
    'utcOffsetMinutes': utcOffset.inMinutes,
    'batteryLevel': batteryLevel,
    'isCharging': isCharging,
    'isPowerSaving': isPowerSaving,
    'thermal': thermal?.name,
    'network': network?.name,
    'isOnline': isOnline,
  });

  /// [time] as ISO 8601 without a time zone, as the clock of the device
  /// showed it.
  static String _localText(DateTime time) {
    final text = time.toIso8601String();
    return text.endsWith('Z') ? text.substring(0, text.length - 1) : text;
  }
}
