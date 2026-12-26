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
import 'package:fiber_services_analytika/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meta/meta.dart';
import 'package:sqlite3/sqlite3.dart';

import 'fake_device_source.dart';

/// The device of the run test running.
late FakeDeviceSource runDevice;

/// The database of the run test running.
late Database runDatabase;

/// Runs [body] as a widget test with the analytics on a database in
/// memory and a device the test pushes.
@isTest
void testRun({required String description, required Future<void> Function(WidgetTester tester) body}) =>
    testWidgets(description, (tester) async {
      runDevice = FakeDeviceSource();
      runDatabase = sqlite3.openInMemory();
      await startAnalytikaForTest(database: runDatabase, device: runDevice);
      try {
        await body(tester);
      } finally {
        if (Analytika.isInitialized.value) {
          await Analytika.dispose();
        }
        runDevice.close().ignore();
      }
    });

/// A battery at [level], discharging unless [isCharging], low at 20 % or
/// less on battery.
AnalytikaBatteryReading battery({required int level, bool isCharging = false, bool isPowerSaving = false}) =>
    AnalytikaBatteryReading(
      level: level,
      isPluggedIn: isCharging,
      isPowerSaving: isPowerSaving,
      isLow: !isCharging && level <= 20,
    );

/// A network of [kind], online unless [isOnline] is `false`.
AnalytikaNetworkReading network({required AnalytikaNetworkKind kind, bool isOnline = true}) =>
    AnalytikaNetworkReading(kind: kind, isOnline: isOnline);

/// The run of this launch.
AnalytikaRun currentRun() => Analytika.runs.current.value ?? (throw StateError('No run.'));
