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
import 'package:flutter_test/flutter_test.dart';

/// The names the previous versions stored, when these values were the enums
/// of the device package: a device keeps them in its JSON columns.
const List<String> _storedNetworkKinds = ['none', 'wifi', 'cellular', 'ethernet', 'other'];
const List<String> _storedThermalStates = ['unknown', 'nominal', 'fair', 'serious', 'critical'];
const List<String> _storedCpuArchitectures = ['arm64', 'x64', 'x86', 'arm', 'other'];

void main() {
  test('the device enums keep the names the database stores', () {
    // Arrange
    const kinds = AnalytikaNetworkKind.values;
    const states = AnalytikaThermalState.values;
    const architectures = AnalytikaCpuArchitecture.values;

    // Act
    final kindNames = kinds.map((kind) => kind.name).toList();
    final stateNames = states.map((state) => state.name).toList();
    final architectureNames = architectures.map((architecture) => architecture.name).toList();

    // Assert
    expect(kindNames, _storedNetworkKinds);
    expect(stateNames, _storedThermalStates);
    expect(architectureNames, _storedCpuArchitectures);
  });

  test('a context stored by the previous version reads back', () {
    // Arrange
    const stored = <String, Object?>{'network': 'cellular', 'isLowBattery': true};

    // Act
    final context = AnalytikaContext.fromJson(stored);

    // Assert
    expect(context.network, AnalytikaNetworkKind.cellular);
    expect(context.isLowBattery, isTrue);
    expect(context.toJson(), stored);
  });

  test('a run start stored by the previous version reads back', () {
    // Arrange
    const stored = <String, Object?>{
      'localTime': '2026-03-01T09:30:00.000',
      'utcOffsetMinutes': 60,
      'batteryLevel': 54,
      'isCharging': false,
      'isPowerSaving': true,
      'thermal': 'serious',
      'network': 'wifi',
      'isOnline': true,
    };

    // Act
    final start = RunStart.fromJson(stored);

    // Assert
    expect(start.thermal, AnalytikaThermalState.serious);
    expect(start.network, AnalytikaNetworkKind.wifi);
    expect(start.toJson(), stored);
  });

  test('a run device stored by the previous version reads back', () {
    // Arrange
    const stored = <String, Object?>{
      'platform': 'macOS',
      'cpuArchitecture': 'arm64',
      'cpuCores': 10,
      'locales': ['fr-FR'],
    };

    // Act
    final device = RunDevice.fromJson(stored);

    // Assert
    expect(device.cpuArchitecture, AnalytikaCpuArchitecture.arm64);
    expect(device.toJson(), stored);
  });

  test('a run start fills only the values it does not know yet', () {
    // Arrange
    final start = RunStart(localTime: DateTime(2026, 3), utcOffset: Duration.zero, network: AnalytikaNetworkKind.wifi);

    // Act
    final filled = start
        .withNetwork(kind: AnalytikaNetworkKind.cellular, isOnline: false)
        .withBattery(level: 30, isCharging: true, isPowerSaving: false)
        .withBattery(level: 10, isCharging: false, isPowerSaving: true);

    // Assert
    expect(filled.network, AnalytikaNetworkKind.wifi);
    expect(filled.isOnline, isFalse);
    expect(filled.batteryLevel, 30);
    expect(filled.isCharging, isTrue);
    expect(filled.isPowerSaving, isFalse);
  });

  test('a context keeps its network when the new one is not told', () {
    // Arrange
    const context = AnalytikaContext(network: AnalytikaNetworkKind.wifi);

    // Act
    final unknown = context.withNetwork(null);
    final low = context.withLowBattery(true);

    // Assert
    expect(unknown.network, AnalytikaNetworkKind.wifi);
    expect(low.isLowBattery, isTrue);
  });
}
