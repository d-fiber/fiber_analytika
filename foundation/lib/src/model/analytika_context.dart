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
import 'package:fiber_analytika/src/model/device_class.dart';
import 'package:fiber_analytika/src/model/json_read.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:flutter/widgets.dart';

/// The setup of the device when a session started or a screen was shown,
/// with nothing that identifies the user or the device.
///
/// Use it to split the analytics by setup, for example to see whether the
/// users of a screen reader leave a screen sooner.
@immutable
final class AnalytikaContext with Parity {
  /// The kind of device, from the size of the view and the system.
  final DeviceClass? deviceClass;

  /// Whether the view was higher than wide.
  final Orientation? orientation;

  /// Whether the system asked for a dark theme.
  final bool? isDarkMode;

  /// The text size asked by the user, rounded to two decimals, `1` by
  /// default.
  final double? textScale;

  /// The preferred language of the device, such as `fr-FR`.
  final String? locale;

  /// Whether a screen reader, such as TalkBack or VoiceOver, was on.
  final bool? isScreenReaderOn;

  /// Whether the user asked for bold text.
  final bool? isBoldText;

  /// Whether the user asked for a high contrast.
  final bool? isHighContrast;

  /// Whether the user asked for fewer animations.
  final bool? isReduceMotion;

  /// The kind of network the device used.
  final AnalytikaNetworkKind? network;

  /// Whether the battery was low, 20 % or less and not charging.
  final bool? isLowBattery;

  /// A context described by what is known of it, the rest `null`.
  const AnalytikaContext({
    this.deviceClass,
    this.orientation,
    this.isDarkMode,
    this.textScale,
    this.locale,
    this.isScreenReaderOn,
    this.isBoldText,
    this.isHighContrast,
    this.isReduceMotion,
    this.network,
    this.isLowBattery,
  });

  /// The context read back from [json], as written by [toJson].
  factory AnalytikaContext.fromJson(Map<String, Object?> json) => AnalytikaContext(
    deviceClass: enumNamed(values: DeviceClass.values, name: json['deviceClass']),
    orientation: enumNamed(values: Orientation.values, name: json['orientation']),
    isDarkMode: boolOf(json['isDarkMode']),
    textScale: doubleOf(json['textScale']),
    locale: stringOf(json['locale']),
    isScreenReaderOn: boolOf(json['isScreenReaderOn']),
    isBoldText: boolOf(json['isBoldText']),
    isHighContrast: boolOf(json['isHighContrast']),
    isReduceMotion: boolOf(json['isReduceMotion']),
    network: enumNamed(values: AnalytikaNetworkKind.values, name: json['network']),
    isLowBattery: boolOf(json['isLowBattery']),
  );

  /// This context on a network of [kind], the network it knew kept when
  /// [kind] is `null`, as in a browser that does not tell it.
  ///
  /// ```dart
  /// context.withNetwork(AnalytikaNetworkKind.wifi).network; // wifi
  /// ```
  AnalytikaContext withNetwork(AnalytikaNetworkKind? kind) => _copyWith(network: kind);

  /// This context with the battery low when [isLow]: on battery, at 20 %
  /// or less.
  AnalytikaContext withLowBattery(bool isLow) => _copyWith(isLowBattery: isLow);

  /// This context with [network] and [isLowBattery] in place of its own,
  /// each one kept when it is left out.
  AnalytikaContext _copyWith({AnalytikaNetworkKind? network, bool? isLowBattery}) => AnalytikaContext(
    deviceClass: deviceClass,
    orientation: orientation,
    isDarkMode: isDarkMode,
    textScale: textScale,
    locale: locale,
    isScreenReaderOn: isScreenReaderOn,
    isBoldText: isBoldText,
    isHighContrast: isHighContrast,
    isReduceMotion: isReduceMotion,
    network: network ?? this.network,
    isLowBattery: isLowBattery ?? this.isLowBattery,
  );

  /// The context as JSON, without the values that are not known.
  Map<String, Object?> toJson() => withoutNulls({
    'deviceClass': deviceClass?.name,
    'orientation': orientation?.name,
    'isDarkMode': isDarkMode,
    'textScale': textScale,
    'locale': locale,
    'isScreenReaderOn': isScreenReaderOn,
    'isBoldText': isBoldText,
    'isHighContrast': isHighContrast,
    'isReduceMotion': isReduceMotion,
    'network': network?.name,
    'isLowBattery': isLowBattery,
  });

  @override
  void props(ParityProps props) => props
    ..value(name: 'deviceClass', value: deviceClass)
    ..value(name: 'orientation', value: orientation)
    ..value(name: 'isDarkMode', value: isDarkMode)
    ..value(name: 'textScale', value: textScale)
    ..value(name: 'locale', value: locale)
    ..value(name: 'isScreenReaderOn', value: isScreenReaderOn)
    ..value(name: 'isBoldText', value: isBoldText)
    ..value(name: 'isHighContrast', value: isHighContrast)
    ..value(name: 'isReduceMotion', value: isReduceMotion)
    ..value(name: 'network', value: network)
    ..value(name: 'isLowBattery', value: isLowBattery);
}
