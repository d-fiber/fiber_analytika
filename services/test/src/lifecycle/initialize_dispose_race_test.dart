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
import 'dart:io';

import 'package:fiber_analytika/recording.dart';
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:fiber_services_analytika/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../support/sample_events.dart';

/// A device whose version of the app is read only once [reading]
/// completes, so that a dispose waits for it.
final class _SlowDevice implements AnalytikaDeviceSource {
  final Completer<AnalytikaAppReading?> reading = Completer<AnalytikaAppReading?>();

  @override
  Future<AnalytikaAppReading?> app() => reading.future;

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory folder;

  Future<void> launch({AnalytikaDeviceSource device = const AnalytikaDeviceSource.none()}) =>
      startAnalytikaForTest(database: sqlite3.open(p.join(folder.path, 'app.sqlite')), device: device);

  setUp(() => folder = Directory.systemTemp.createTempSync('analytika_lifecycle'));

  tearDown(() async {
    await Analytika.dispose();
    folder.deleteSync(recursive: true);
  });

  test('initialize called right after an unawaited dispose starts once it completed', () async {
    // Arrange
    await launch();

    // Act
    final disposing = Analytika.dispose();
    await launch();
    await disposing;

    // Assert
    expect(Analytika.isInitialized.value, isTrue);
    expect(Analytika.sessions.currentId, isNotNull);
    expect(AnalytikaLink.isStarted, isTrue);
  });

  test('initialize called while dispose waits for the device leaves the screens recorded', () async {
    // Arrange
    final device = _SlowDevice();
    await launch(device: device);

    // Act
    final disposing = Analytika.dispose();
    await Future<void>.delayed(Duration.zero);
    final launching = launch();
    device.reading.complete(null);
    await disposing;
    await launching;

    // Assert
    expect(Analytika.isInitialized.value, isTrue);
    expect(AnalytikaLink.isInitialized.value, isTrue);
    expect(AnalytikaLink.isStarted, isTrue);
  });

  test('an event tracked after initialize raced a dispose is written', () async {
    // Arrange
    await launch();
    final disposing = Analytika.dispose();
    await launch();
    await disposing;

    // Act
    trackEvent(const ProductAdded());

    // Assert
    expect(Analytika.events.name(ProductAdded.eventName).count.value, 1);
  });

  test('two disposes in a row with an initialize between them leave the analytics stopped', () async {
    // Arrange
    await launch();

    // Act
    final first = Analytika.dispose();
    final launching = launch();
    final second = Analytika.dispose();
    await Future.wait([first, launching, second]);

    // Assert
    expect(Analytika.isInitialized.value, isFalse);
    expect(AnalytikaLink.isInitialized.value, isFalse);
  });
}
