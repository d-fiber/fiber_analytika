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
import 'package:fiber_services_analytika/src/context/reading/analytika_app_reading.dart';
import 'package:fiber_services_analytika/src/context/reading/analytika_battery_reading.dart';
import 'package:fiber_services_analytika/src/context/reading/analytika_cpu_reading.dart';
import 'package:fiber_services_analytika/src/context/reading/analytika_hardware_reading.dart';
import 'package:fiber_services_analytika/src/context/reading/analytika_memory_reading.dart';
import 'package:fiber_services_analytika/src/context/reading/analytika_network_reading.dart';
import 'package:fiber_services_analytika/src/context/reading/analytika_region_reading.dart';
import 'package:fiber_services_analytika/src/context/reading/analytika_storage_reading.dart';

/// Where the analytics read the device: its description once per run, and
/// the changes of its network, battery, heat and clock while it runs.
///
/// The analytics own this interface so that they need no native code of
/// their own: whoever starts them hands the device over, which
/// `Analytika.initialize()` reads when it is given none. A test gives
/// [AnalytikaDeviceSource.none], or a fake of its own, so that nothing
/// native runs:
///
/// ```dart
/// await startAnalytikaForTest(
///   database: sqlite3.openInMemory(),
///   device: const AnalytikaDeviceSource.none(),
/// );
/// ```
///
/// A read that gives `null`, or takes more than three seconds, leaves its
/// part of the run unknown; a stream that never emits leaves the context
/// without it.
abstract interface class AnalytikaDeviceSource {
  /// A device that reports nothing, for a test that does not look at the
  /// device: the runs and the sessions keep only what Flutter knows.
  const factory AnalytikaDeviceSource.none() = _NoDeviceSource;

  /// The app: name, id, version, build.
  Future<AnalytikaAppReading?> app();

  /// The maker, the model and the system.
  Future<AnalytikaHardwareReading?> hardware();

  /// The processor, given on a desktop only.
  Future<AnalytikaCpuReading?> cpu();

  /// The memory of the device.
  Future<AnalytikaMemoryReading?> memory();

  /// The storage of the app: total and free.
  Future<AnalytikaStorageReading?> storage();

  /// The time zone.
  Future<AnalytikaRegionReading?> region();

  /// Each change of the network, starting with the current one.
  Stream<AnalytikaNetworkReading> get network;

  /// Each change of the battery, starting with the current one.
  Stream<AnalytikaBatteryReading> get battery;

  /// Each change of the heat of the device, starting with the current one.
  Stream<AnalytikaThermalState> get thermal;

  /// Each change of the time or of the time zone, on Android and iOS.
  Stream<void> get clockChanges;
}

final class _NoDeviceSource implements AnalytikaDeviceSource {
  const _NoDeviceSource();

  @override
  Future<AnalytikaAppReading?> app() async => null;

  @override
  Future<AnalytikaHardwareReading?> hardware() async => null;

  @override
  Future<AnalytikaCpuReading?> cpu() async => null;

  @override
  Future<AnalytikaMemoryReading?> memory() async => null;

  @override
  Future<AnalytikaStorageReading?> storage() async => null;

  @override
  Future<AnalytikaRegionReading?> region() async => null;

  @override
  Stream<AnalytikaNetworkReading> get network => const Stream.empty();

  @override
  Stream<AnalytikaBatteryReading> get battery => const Stream.empty();

  @override
  Stream<AnalytikaThermalState> get thermal => const Stream.empty();

  @override
  Stream<void> get clockChanges => const Stream.empty();
}
