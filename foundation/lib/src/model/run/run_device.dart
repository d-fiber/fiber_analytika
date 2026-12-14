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

import 'package:fiber_analytika/src/model/device/analytika_cpu_architecture.dart';
import 'package:fiber_analytika/src/model/json_read.dart';
import 'package:fiber_analytika/src/model/run/run_platform.dart';
import 'package:flutter/foundation.dart';

/// The device a run happened on, as it was when the run started: what to
/// set up on a simulator or a test device to see the same thing.
///
/// It never holds what identifies the person or the device itself: no
/// device id, no device name, no account, no address, no location. A value
/// stays `null` where the platform does not give it.
@immutable
final class RunDevice {
  /// The platform Flutter runs on.
  final RunPlatform platform;

  /// The name of the system, such as `Android`, `iOS` or `macOS`.
  final String? osName;

  /// The version of the system, such as `17.4` or `14`.
  final String? osVersion;

  /// The maker of the device, such as `Apple` or `samsung`.
  final String? manufacturer;

  /// The model of the device, such as `iPhone15,2` or `SM-S911B`.
  final String? model;

  /// The architecture of the processor, given by the system on a desktop
  /// only.
  final AnalytikaCpuArchitecture? cpuArchitecture;

  /// The number of logical cores of the processor, given by the system on
  /// a desktop only.
  final int? cpuCores;

  /// The memory of the device, in bytes.
  final int? memoryTotalBytes;

  /// The size of the storage of the app, in bytes, rounded to 100 MiB.
  final int? storageTotalBytes;

  /// The free storage when the run started, in bytes, rounded down to
  /// 100 MiB.
  final int? storageFreeBytes;

  /// The width of the first view, in logical pixels.
  final double? screenWidth;

  /// The height of the first view, in logical pixels.
  final double? screenHeight;

  /// The physical pixels per logical pixel of the first view.
  final double? pixelRatio;

  /// The languages of the device, the preferred first, such as `fr-FR`.
  final List<String> locales;

  /// The IANA time zone, such as `Europe/Paris`.
  final String? timeZone;

  /// Whether the system asked for a dark theme.
  final bool? isDarkMode;

  /// The text size asked by the user, rounded to two decimals.
  final double? textScale;

  /// Whether a screen reader, such as TalkBack or VoiceOver, was on.
  final bool? isScreenReaderOn;

  /// Whether the user asked for bold text.
  final bool? isBoldText;

  /// Whether the user asked for a high contrast.
  final bool? isHighContrast;

  /// Whether the user asked for fewer animations.
  final bool? isReduceMotion;

  /// A device described by what is known of it, the rest `null`.
  const RunDevice({
    required this.platform,
    this.osName,
    this.osVersion,
    this.manufacturer,
    this.model,
    this.cpuArchitecture,
    this.cpuCores,
    this.memoryTotalBytes,
    this.storageTotalBytes,
    this.storageFreeBytes,
    this.screenWidth,
    this.screenHeight,
    this.pixelRatio,
    this.locales = const [],
    this.timeZone,
    this.isDarkMode,
    this.textScale,
    this.isScreenReaderOn,
    this.isBoldText,
    this.isHighContrast,
    this.isReduceMotion,
  });

  /// The device read back from [json], as written by [toJson].
  factory RunDevice.fromJson(Map<String, Object?> json) => RunDevice(
    platform: enumNamed(values: RunPlatform.values, name: json['platform']) ?? RunPlatform.android,
    osName: stringOf(json['osName']),
    osVersion: stringOf(json['osVersion']),
    manufacturer: stringOf(json['manufacturer']),
    model: stringOf(json['model']),
    cpuArchitecture: enumNamed(values: AnalytikaCpuArchitecture.values, name: json['cpuArchitecture']),
    cpuCores: intOf(json['cpuCores']),
    memoryTotalBytes: intOf(json['memoryTotalBytes']),
    storageTotalBytes: intOf(json['storageTotalBytes']),
    storageFreeBytes: intOf(json['storageFreeBytes']),
    screenWidth: doubleOf(json['screenWidth']),
    screenHeight: doubleOf(json['screenHeight']),
    pixelRatio: doubleOf(json['pixelRatio']),
    locales: stringsOf(json['locales']),
    timeZone: stringOf(json['timeZone']),
    isDarkMode: boolOf(json['isDarkMode']),
    textScale: doubleOf(json['textScale']),
    isScreenReaderOn: boolOf(json['isScreenReaderOn']),
    isBoldText: boolOf(json['isBoldText']),
    isHighContrast: boolOf(json['isHighContrast']),
    isReduceMotion: boolOf(json['isReduceMotion']),
  );

  /// The device as JSON, without the values that are not known.
  Map<String, Object?> toJson() => withoutNulls({
    'platform': platform.name,
    'osName': osName,
    'osVersion': osVersion,
    'manufacturer': manufacturer,
    'model': model,
    'cpuArchitecture': cpuArchitecture?.name,
    'cpuCores': cpuCores,
    'memoryTotalBytes': memoryTotalBytes,
    'storageTotalBytes': storageTotalBytes,
    'storageFreeBytes': storageFreeBytes,
    'screenWidth': screenWidth,
    'screenHeight': screenHeight,
    'pixelRatio': pixelRatio,
    'locales': locales,
    'timeZone': timeZone,
    'isDarkMode': isDarkMode,
    'textScale': textScale,
    'isScreenReaderOn': isScreenReaderOn,
    'isBoldText': isBoldText,
    'isHighContrast': isHighContrast,
    'isReduceMotion': isReduceMotion,
  });
}
