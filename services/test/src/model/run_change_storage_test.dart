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

import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _at = DateTime.utc(2026, 3);

void main() {
  test('a change of network is stored as before', () {
    // Arrange
    final change = NetworkChanged(kind: AnalytikaNetworkKind.cellular, isOnline: false, at: _at);

    // Act
    final value = change.storedValue;

    // Assert
    expect(change.storedKind, 'network');
    expect(value, 'cellular:offline');
  });

  test('a change of heat is stored as before', () {
    // Arrange
    final change = ThermalChanged(state: AnalytikaThermalState.serious, at: _at);

    // Act
    final value = change.storedValue;

    // Assert
    expect(change.storedKind, 'thermal');
    expect(value, 'serious');
  });

  test('changes stored by the previous version read back', () {
    // Arrange
    const network = 'wifi:online';
    const thermal = 'critical';

    // Act
    // ignore: invalid_use_of_internal_member
    final networkChange = RunChange.fromStored(kind: 'network', value: network, at: _at);
    // ignore: invalid_use_of_internal_member
    final thermalChange = RunChange.fromStored(kind: 'thermal', value: thermal, at: _at);

    // Assert
    expect(
      networkChange,
      isA<NetworkChanged>()
          .having((change) => change.kind, 'kind', AnalytikaNetworkKind.wifi)
          .having((change) => change.isOnline, 'isOnline', isTrue),
    );
    expect(
      thermalChange,
      isA<ThermalChanged>().having((change) => change.state, 'state', AnalytikaThermalState.critical),
    );
  });
}
