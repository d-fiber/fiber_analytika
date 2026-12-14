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

import 'dart:async';

import 'package:fiber_services_analytika/fiber_services_analytika.dart';

/// A device whose app has a fixed version and whose network, battery,
/// heat and clock the test pushes.
final class FakeDeviceSource implements AnalytikaDeviceSource {
  /// The version of the app.
  final String version;

  /// The time zone the system reports.
  String timeZone = 'Europe/Paris';

  /// The changes of the network the test pushes.
  final StreamController<AnalytikaNetworkReading> networks = StreamController<AnalytikaNetworkReading>.broadcast(
    sync: true,
  );

  /// The changes of the battery the test pushes.
  final StreamController<AnalytikaBatteryReading> batteries = StreamController<AnalytikaBatteryReading>.broadcast(
    sync: true,
  );

  /// The changes of the heat the test pushes.
  final StreamController<AnalytikaThermalState> thermals = StreamController<AnalytikaThermalState>.broadcast(
    sync: true,
  );

  /// The changes of the clock the test pushes.
  final StreamController<void> clocks = StreamController<void>.broadcast(sync: true);

  /// A device whose app is at [version].
  FakeDeviceSource([this.version = '1.4.0']);

  /// Closes the streams the test pushes to.
  Future<void> close() async {
    await networks.close();
    await batteries.close();
    await thermals.close();
    await clocks.close();
  }

  @override
  Future<AnalytikaAppReading?> app() async =>
      AnalytikaAppReading(name: 'Shop', packageName: 'com.example.shop', version: version, buildNumber: '42');

  @override
  Future<AnalytikaHardwareReading?> hardware() async =>
      const AnalytikaHardwareReading(manufacturer: 'Google', model: 'Pixel 8', osName: 'Android', osVersion: '15');

  @override
  Future<AnalytikaCpuReading?> cpu() async => null;

  @override
  Future<AnalytikaMemoryReading?> memory() async => const AnalytikaMemoryReading(totalBytes: 8589934592);

  @override
  Future<AnalytikaStorageReading?> storage() async =>
      const AnalytikaStorageReading(totalBytes: 137438953472, freeBytes: 68719476736);

  @override
  Future<AnalytikaRegionReading?> region() async => AnalytikaRegionReading(timeZoneId: timeZone);

  @override
  Stream<AnalytikaNetworkReading> get network => networks.stream;

  @override
  Stream<AnalytikaBatteryReading> get battery => batteries.stream;

  @override
  Stream<AnalytikaThermalState> get thermal => thermals.stream;

  @override
  Stream<void> get clockChanges => clocks.stream;
}
