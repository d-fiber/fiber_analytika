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
import 'package:flutter/foundation.dart';

/// One change of the device or of the app during a run, read back with
/// `Analytika.runs.timeline(id)` in the order they happened.
///
/// The kinds form a closed family, so a `switch` over them is checked by
/// the analyzer:
///
/// ```dart
/// final label = switch (change) {
///   NetworkChanged(:final kind, :final isOnline) =>
///     '${kind?.name}, ${isOnline ? 'online' : 'offline'}',
///   BatteryLevelChanged(:final level) => '$level %',
///   _ => change.runtimeType.toString(),
/// };
/// ```
@immutable
sealed class RunChange {
  /// When it happened, in UTC.
  final DateTime at;

  const RunChange(this.at);

  /// The change kept as [kind] and [value] in the database, at [at], `null`
  /// for a kind or a value this version does not know.
  @internal
  static RunChange? fromStored({required String kind, required String value, required DateTime at}) => switch (kind) {
    'network' => NetworkChanged._fromValue(value: value, at: at),
    'batteryLevel' => switch (int.tryParse(value)) {
      final int level => BatteryLevelChanged(level: level, at: at),
      null => null,
    },
    'charging' => ChargingChanged(isCharging: value == 'true', at: at),
    'powerSaving' => PowerSavingChanged(isOn: value == 'true', at: at),
    'thermal' => switch (enumNamed(values: AnalytikaThermalState.values, name: value)) {
      final AnalytikaThermalState state => ThermalChanged(state: state, at: at),
      null => null,
    },
    'lifecycle' => LifecycleChanged(isForeground: value == 'foreground', at: at),
    'timeZone' => TimeZoneChanged._fromValue(value: value, at: at),
    'clock' => switch (int.tryParse(value)) {
      final int minutes => ClockChanged(
        utcOffset: Duration(minutes: minutes),
        at: at,
      ),
      null => null,
    },
    'locales' => LocalesChanged(locales: value.isEmpty ? const [] : value.split(','), at: at),
    _ => null,
  };

  /// The name of its kind in the database.
  @internal
  String get storedKind;

  /// Its value as the database keeps it.
  @internal
  String get storedValue;

  /// The change as JSON, for the export.
  Map<String, Object?> toJson() => {'at': at.toIso8601String(), 'kind': storedKind, ...fields};

  /// The values of the change, for [toJson].
  @protected
  Map<String, Object?> get fields;
}

/// The kind of network, or its access to the internet, changed.
final class NetworkChanged extends RunChange {
  /// The kind of network, `null` where the system does not tell it, as in
  /// a browser.
  final AnalytikaNetworkKind? kind;

  /// Whether the internet answered.
  final bool isOnline;

  /// The network became [kind], online when [isOnline].
  const NetworkChanged({required this.kind, required this.isOnline, required DateTime at}) : super(at);

  static NetworkChanged? _fromValue({required String value, required DateTime at}) {
    final parts = value.split(':');
    if (parts.length != 2) return null;
    return NetworkChanged(
      kind: enumNamed(values: AnalytikaNetworkKind.values, name: parts.first),
      isOnline: parts.last == 'online',
      at: at,
    );
  }

  @override
  String get storedKind => 'network';

  @override
  String get storedValue => '${kind?.name ?? ''}:${isOnline ? 'online' : 'offline'}';

  @override
  Map<String, Object?> get fields => withoutNulls({'network': kind?.name, 'isOnline': isOnline});
}

/// The level of the battery changed.
final class BatteryLevelChanged extends RunChange {
  /// The charge, from 0 to 100.
  final int level;

  /// The battery is at [level] percent.
  const BatteryLevelChanged({required this.level, required DateTime at}) : super(at);

  @override
  String get storedKind => 'batteryLevel';

  @override
  String get storedValue => '$level';

  @override
  Map<String, Object?> get fields => {'level': level};
}

/// The device was plugged in or unplugged.
final class ChargingChanged extends RunChange {
  /// Whether it is plugged in, charging or full.
  final bool isCharging;

  /// The device is charging or full when [isCharging].
  const ChargingChanged({required this.isCharging, required DateTime at}) : super(at);

  @override
  String get storedKind => 'charging';

  @override
  String get storedValue => '$isCharging';

  @override
  Map<String, Object?> get fields => {'isCharging': isCharging};
}

/// The power saving mode of the system was turned on or off.
final class PowerSavingChanged extends RunChange {
  /// Whether it is on.
  final bool isOn;

  /// The power saving mode is on when [isOn].
  const PowerSavingChanged({required this.isOn, required DateTime at}) : super(at);

  @override
  String get storedKind => 'powerSaving';

  @override
  String get storedValue => '$isOn';

  @override
  Map<String, Object?> get fields => {'isOn': isOn};
}

/// The system rated the heat of the device differently.
final class ThermalChanged extends RunChange {
  /// How hot the system rates it.
  final AnalytikaThermalState state;

  /// The device is now [state].
  const ThermalChanged({required this.state, required DateTime at}) : super(at);

  @override
  String get storedKind => 'thermal';

  @override
  String get storedValue => state.name;

  @override
  Map<String, Object?> get fields => {'state': state.name};
}

/// The app went to the background or came back to the foreground.
final class LifecycleChanged extends RunChange {
  /// Whether it is in the foreground.
  final bool isForeground;

  /// The app is in the foreground when [isForeground].
  const LifecycleChanged({required this.isForeground, required DateTime at}) : super(at);

  @override
  String get storedKind => 'lifecycle';

  @override
  String get storedValue => isForeground ? 'foreground' : 'background';

  @override
  Map<String, Object?> get fields => {'isForeground': isForeground};
}

/// The time zone of the device changed, as when the user travels.
final class TimeZoneChanged extends RunChange {
  /// The IANA time zone, such as `Europe/Paris`, `null` when the system
  /// does not tell it.
  final String? timeZone;

  /// How far the clock is ahead of UTC.
  final Duration utcOffset;

  /// The device is now in [timeZone], [utcOffset] ahead of UTC.
  const TimeZoneChanged({required this.utcOffset, required DateTime at, this.timeZone}) : super(at);

  static TimeZoneChanged? _fromValue({required String value, required DateTime at}) {
    final separator = value.indexOf('|');
    final minutes = int.tryParse(separator < 0 ? value : value.substring(0, separator));
    if (minutes == null) return null;
    final zone = separator < 0 ? '' : value.substring(separator + 1);
    return TimeZoneChanged(
      utcOffset: Duration(minutes: minutes),
      timeZone: zone.isEmpty ? null : zone,
      at: at,
    );
  }

  @override
  String get storedKind => 'timeZone';

  @override
  String get storedValue => '${utcOffset.inMinutes}|${timeZone ?? ''}';

  @override
  Map<String, Object?> get fields => withoutNulls({'timeZone': timeZone, 'utcOffsetMinutes': utcOffset.inMinutes});
}

/// The time of the device was set, its time zone unchanged.
final class ClockChanged extends RunChange {
  /// How far the clock is ahead of UTC.
  final Duration utcOffset;

  /// The time was set, the clock [utcOffset] ahead of UTC.
  const ClockChanged({required this.utcOffset, required DateTime at}) : super(at);

  @override
  String get storedKind => 'clock';

  @override
  String get storedValue => '${utcOffset.inMinutes}';

  @override
  Map<String, Object?> get fields => {'utcOffsetMinutes': utcOffset.inMinutes};
}

/// The languages of the device changed.
final class LocalesChanged extends RunChange {
  /// The languages, such as `fr-FR`.
  final List<String> locales;

  /// The languages are now [locales], the preferred first.
  const LocalesChanged({required this.locales, required DateTime at}) : super(at);

  @override
  String get storedKind => 'locales';

  @override
  String get storedValue => locales.join(',');

  @override
  Map<String, Object?> get fields => {'locales': locales};
}
