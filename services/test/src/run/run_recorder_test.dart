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

import 'dart:io';

import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:fiber_services_analytika/testing.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../support/fake_device_source.dart';
import '../../support/run_harness.dart';
import '../../support/scenario_harness.dart';

void main() {
  testRun(
    description: 'a run starts with the app and the device',
    body: (tester) async {
      // Arrange
      await waitForAnalytikaDescription();

      // Act
      final run = currentRun();

      // Assert
      expect(run.ending, AnalytikaRunEnding.running);
      expect(run.app.name, 'Shop');
      expect(run.app.version, '1.4.0');
      expect(run.app.buildNumber, '42');
      expect(run.app.buildMode, AnalytikaBuildMode.debug);
      expect(run.device.manufacturer, 'Google');
      expect(run.device.model, 'Pixel 8');
      expect(run.device.osName, 'Android');
      expect(run.device.osVersion, '15');
      expect(run.device.memoryTotalBytes, 8589934592);
      expect(run.device.storageTotalBytes, 137438953472);
      expect(run.device.storageFreeBytes, 68719476736);
      expect(run.device.timeZone, 'Europe/Paris');
      expect(run.device.cpuCores, isNull);
      expect(run.device.screenWidth, 800);
      expect(run.device.pixelRatio, isNotNull);
      expect(run.device.locales, isNotEmpty);
      expect(run.device.isDarkMode, isFalse);
      expect(run.start.utcOffset, DateTime.now().timeZoneOffset);
    },
  );

  testRun(
    description: 'the first reports fill the start of the run',
    body: (tester) async {
      // Arrange
      final before = currentRun().start;

      // Act
      runDevice.batteries.add(battery(level: 80, isPowerSaving: true));
      runDevice.networks.add(network(kind: AnalytikaNetworkKind.wifi));
      runDevice.thermals.add(AnalytikaThermalState.fair);

      // Assert
      final start = currentRun().start;
      expect(before.batteryLevel, isNull);
      expect(start.batteryLevel, 80);
      expect(start.isCharging, isFalse);
      expect(start.isPowerSaving, isTrue);
      expect(start.network, AnalytikaNetworkKind.wifi);
      expect(start.isOnline, isTrue);
      expect(start.thermal, AnalytikaThermalState.fair);
      expect(Analytika.runs.timeline(currentRun().id).value, isEmpty);
    },
  );

  testRun(
    description: 'a drop of one point of battery is consumed at once',
    body: (tester) async {
      // Arrange
      runDevice.batteries.add(battery(level: 20));
      final heard = <int?>[];
      final subscription = Analytika.runs.current.batteryConsumed.stream.listen(heard.add);
      await tester.pump();

      // Act
      runDevice.batteries.add(battery(level: 19));
      await tester.pump();

      // Assert
      expect(currentRun().totals.batteryConsumed, 1);
      expect(heard, [0, 1]);
      final change = Analytika.runs.timeline(currentRun().id).value.single;
      expect(change, isA<BatteryLevelChanged>());
      expect((change as BatteryLevelChanged).level, 19);
      subscription.cancel().ignore();
    },
  );

  testRun(
    description: 'the time on the charger consumes nothing',
    body: (tester) async {
      // Arrange
      runDevice.batteries
        ..add(battery(level: 50))
        ..add(battery(level: 48));

      // Act
      runDevice.batteries.add(battery(level: 48, isCharging: true));
      await tester.pump(const Duration(minutes: 10));
      runDevice.batteries
        ..add(battery(level: 60, isCharging: true))
        ..add(battery(level: 60))
        ..add(battery(level: 59));
      await tester.pump(const Duration(minutes: 5));

      // Assert
      final totals = currentRun().totals;
      expect(totals.batteryConsumed, 3);
      expect(totals.chargingTime, const Duration(minutes: 10));
      final kinds = Analytika.runs.timeline(currentRun().id).value.map((change) => change.runtimeType).toList();
      expect(kinds, [BatteryLevelChanged, ChargingChanged, BatteryLevelChanged, ChargingChanged, BatteryLevelChanged]);
    },
  );

  testRun(
    description: 'the offline time grows while offline and is right on read',
    body: (tester) async {
      // Arrange
      runDevice.networks.add(network(kind: AnalytikaNetworkKind.wifi));
      await tester.pump(const Duration(minutes: 1));

      // Act
      runDevice.networks.add(network(kind: AnalytikaNetworkKind.wifi, isOnline: false));
      await tester.pump(const Duration(minutes: 2));
      final whileOffline = currentRun().totals;
      await tester.pump(const Duration(minutes: 1));
      runDevice.networks.add(network(kind: AnalytikaNetworkKind.cellular));
      await tester.pump(const Duration(minutes: 3));

      // Assert
      expect(whileOffline.offlineTime, const Duration(minutes: 2));
      final totals = currentRun().totals;
      expect(totals.offlineTime, const Duration(minutes: 3));
      expect(totals.networkChanges, 2);
      expect(totals.duration, const Duration(minutes: 7));
      final changes = Analytika.runs.timeline(currentRun().id).value.cast<NetworkChanged>();
      expect(changes.map((change) => change.isOnline), [false, true]);
      expect(changes.last.kind, AnalytikaNetworkKind.cellular);
    },
  );

  testRun(
    description: 'a run counts its trips to the background and its active time',
    body: (tester) async {
      // Arrange
      await tester.pump(const Duration(minutes: 1));

      // Act
      goToBackground(tester);
      await tester.pump(const Duration(minutes: 4));
      comeBack(tester);
      await tester.pump(const Duration(minutes: 2));

      // Assert
      final totals = currentRun().totals;
      expect(totals.lifecycleSwitches, 2);
      expect(totals.activeTime, const Duration(minutes: 3));
      expect(totals.duration, const Duration(minutes: 7));
      final changes = Analytika.runs.timeline(currentRun().id).value.cast<LifecycleChanged>();
      expect(changes.map((change) => change.isForeground), [false, true]);
    },
  );

  testRun(
    description: 'the heat, the power saving and the languages go in the timeline',
    body: (tester) async {
      // Arrange
      runDevice
        ..thermals.add(AnalytikaThermalState.nominal)
        ..batteries.add(battery(level: 70));

      // Act
      runDevice
        ..thermals.add(AnalytikaThermalState.serious)
        ..batteries.add(battery(level: 70, isPowerSaving: true));
      tester.platformDispatcher.localesTestValue = const [Locale('fr', 'FR'), Locale('en', 'US')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await tester.pump();

      // Assert
      final changes = Analytika.runs.timeline(currentRun().id).value;
      expect((changes[0] as ThermalChanged).state, AnalytikaThermalState.serious);
      expect((changes[1] as PowerSavingChanged).isOn, isTrue);
      expect((changes[2] as LocalesChanged).locales, ['fr-FR', 'en-US']);
    },
  );

  testRun(
    description: 'a change of the clock tells a new time zone from a time set',
    body: (tester) async {
      // Arrange
      await waitForAnalytikaDescription();
      runDevice.timeZone = 'America/New_York';

      // Act
      runDevice.clocks.add(null);
      await tester.pump();
      runDevice.clocks.add(null);
      await tester.pump();

      // Assert
      final changes = Analytika.runs.timeline(currentRun().id).value;
      expect((changes[0] as TimeZoneChanged).timeZone, 'America/New_York');
      expect(changes[1], isA<ClockChanged>());
    },
  );

  testRun(
    description: 'each session points to its run',
    body: (tester) async {
      // Arrange
      final run = currentRun();

      // Act
      final session = Analytika.sessions.current.value;

      // Assert
      expect(session?.runId, run.id);
    },
  );

  testRun(
    description: 'the statistics count the battery per hour on battery',
    body: (tester) async {
      // Arrange
      runDevice.batteries.add(battery(level: 90));
      await tester.pump(const Duration(minutes: 30));

      // Act
      runDevice.batteries.add(battery(level: 87));
      await tester.pump(const Duration(minutes: 30));
      runDevice.networks
        ..add(network(kind: AnalytikaNetworkKind.wifi))
        ..add(network(kind: AnalytikaNetworkKind.none, isOnline: false));
      await tester.pump(const Duration(minutes: 15));

      // Assert
      final statistics = Analytika.runs.statistics.value;
      expect(statistics.runs, 1);
      expect(statistics.batteryConsumed, 3);
      expect(statistics.batteryTime, const Duration(minutes: 75));
      expect(statistics.batteryPerHour, closeTo(2.4, 0.001));
      expect(statistics.totalOfflineTime, const Duration(minutes: 15));
      expect(statistics.offlineShare, closeTo(0.2, 0.001));
    },
  );

  testRun(
    description: 'a stream of the run adds a value only when it changed',
    body: (tester) async {
      // Arrange
      runDevice.networks.add(network(kind: AnalytikaNetworkKind.wifi));
      final heard = <int?>[];
      final subscription = Analytika.runs.current.networkChanges.stream.listen(heard.add);
      await tester.pump();

      // Act
      runDevice.batteries.add(battery(level: 50));
      await tester.pump();
      runDevice.networks.add(network(kind: AnalytikaNetworkKind.ethernet));
      await tester.pump();

      // Assert
      expect(heard, [0, 1]);
      subscription.cancel().ignore();
    },
  );

  testWidgets('a run the system stopped keeps its totals and is closed at '
      'the next launch', (tester) async {
    // Arrange
    final folder = Directory.systemTemp.createTempSync('analytika');
    addTearDown(() => folder.deleteSync(recursive: true));
    final path = p.join(folder.path, 'app.sqlite');
    final device = FakeDeviceSource();
    await startAnalytikaForTest(database: sqlite3.open(path), device: device);
    await tester.pumpWidget(scenarioApp(const Text('Home')));
    device.batteries
      ..add(battery(level: 40))
      ..add(battery(level: 38));
    await tester.pump(const Duration(minutes: 2));
    goToBackground(tester);
    await tester.pump(const Duration(minutes: 1));
    final stopped = currentRun().id;
    await abandonAnalytikaForTest();
    final raw = sqlite3.open(path);
    final kept = [
      for (final row in raw.select('SELECT battery_consumed, ending FROM analytika_runs'))
        '${row['battery_consumed']} ${row['ending']}',
    ];
    raw.close();
    comeBack(tester);

    // Act
    await startAnalytikaForTest(database: sqlite3.open(path), device: device);

    // Assert
    final run = Analytika.runs.byId(stopped).value;
    expect(kept, ['2 running']);
    expect(run?.ending, AnalytikaRunEnding.stoppedInBackground);
    expect(run?.totals.batteryConsumed, 2);
    expect(run?.totals.duration, const Duration(minutes: 3));
    expect(run?.totals.activeTime, const Duration(minutes: 2));
    expect(run?.endedAt, isNotNull);
    final session = Analytika.sessions.all.value.last;
    final visit = Analytika.screens.visits(session.id).value.single;
    expect(visit.exit, ScreenExit.background);
    expect(Analytika.runs.all.value, hasLength(2));
    await Analytika.dispose();
    await device.close();
  });

  testWidgets('a run ends as closed when the analytics are disposed', (tester) async {
    // Arrange
    final folder = Directory.systemTemp.createTempSync('analytika');
    addTearDown(() => folder.deleteSync(recursive: true));
    final path = p.join(folder.path, 'app.sqlite');
    await startAnalytikaForTest(database: sqlite3.open(path));
    final id = currentRun().id;

    // Act
    await Analytika.dispose();

    // Assert
    final raw = sqlite3.open(path);
    final row = raw.select('SELECT ending, ended_at FROM analytika_runs WHERE id = ?', [id.value]).single;
    raw.close();
    expect(row['ending'], 'closed');
    expect(row['ended_at'], isNotNull);
  });

  testRun(
    description: 'clearing the sessions keeps the current run only',
    body: (tester) async {
      // Arrange
      final database = runDatabase;
      final current = currentRun().id;
      database.execute(
        'INSERT INTO analytika_runs (started_at, ending, last_seen_at, app, '
        'device, start, active_ms, charging_ms, offline_ms) '
        "VALUES (0, 'closed', 0, '{}', '{}', '{}', 0, 0, 0)",
      );

      // Act
      Analytika.sessions.clear();

      // Assert
      expect(Analytika.runs.all.value.single.id, current);
    },
  );
}
