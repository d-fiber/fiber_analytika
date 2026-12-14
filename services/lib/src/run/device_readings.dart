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

import 'dart:ui';

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_services_analytika/src/context/reading/analytika_cpu_reading.dart';
import 'package:fiber_services_analytika/src/context/reading/analytika_hardware_reading.dart';
import 'package:fiber_services_analytika/src/context/reading/analytika_memory_reading.dart';
import 'package:fiber_services_analytika/src/context/reading/analytika_storage_reading.dart';
import 'package:meta/meta.dart';

/// What the `AnalytikaDeviceSource` read of the device for a run, each reading `null` while
/// the system has not given it or gave nothing.
@internal
@immutable
final class DeviceReadings {
  /// The system, its version, the maker and the model.
  final AnalytikaHardwareReading? hardware;

  /// The architecture and the cores of the processor.
  final AnalytikaCpuReading? cpu;

  /// The memory of the device.
  final AnalytikaMemoryReading? memory;

  /// The storage of the device.
  final AnalytikaStorageReading? storage;

  /// The readings of [hardware], [cpu], [memory] and [storage].
  const DeviceReadings({this.hardware, this.cpu, this.memory, this.storage});

  /// The device of a run: these readings, with the screen, the display
  /// and the accessibility that [dispatcher] tells, the languages
  /// [locales] and the time zone [timeZone].
  ///
  /// The size of the screen is in logical pixels of the first view, `null`
  /// before the engine gives one.
  RunDevice describe({
    required PlatformDispatcher dispatcher,
    required List<String> locales,
    required String? timeZone,
  }) {
    final view = firstViewOf(dispatcher);
    final features = dispatcher.accessibilityFeatures;
    return RunDevice(
      platform: RunPlatform.current,
      osName: nonEmpty(hardware?.osName),
      osVersion: nonEmpty(hardware?.osVersion),
      manufacturer: nonEmpty(hardware?.manufacturer),
      model: nonEmpty(hardware?.model),
      cpuArchitecture: cpu?.architecture,
      cpuCores: cpu?.cores,
      memoryTotalBytes: memory?.totalBytes,
      storageTotalBytes: storage?.totalBytes,
      storageFreeBytes: storage?.freeBytes,
      screenWidth: view == null ? null : view.physicalSize.width / view.devicePixelRatio,
      screenHeight: view == null ? null : view.physicalSize.height / view.devicePixelRatio,
      pixelRatio: view?.devicePixelRatio,
      locales: locales,
      timeZone: timeZone,
      isDarkMode: dispatcher.platformBrightness == Brightness.dark,
      textScale: (dispatcher.textScaleFactor * 100).roundToDouble() / 100,
      isScreenReaderOn: features.accessibleNavigation,
      isBoldText: features.boldText,
      isHighContrast: features.highContrast,
      isReduceMotion: features.disableAnimations,
    );
  }
}

/// [value], `null` when the system gave an empty text, so that a run
/// keeps only what is known.
@internal
String? nonEmpty(String? value) => value == null || value.isEmpty ? null : value;
