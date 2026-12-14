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

import 'package:clock/clock.dart';
import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_services_analytika/src/context/analytika_device_source.dart';
import 'package:fiber_services_analytika/src/context/context_tracker.dart';
import 'package:fiber_services_analytika/src/context/reading/analytika_app_reading.dart';
import 'package:fiber_services_analytika/src/context/reading/analytika_battery_reading.dart';
import 'package:fiber_services_analytika/src/context/reading/analytika_network_reading.dart';
import 'package:fiber_services_analytika/src/model/run/run_change.dart';
import 'package:fiber_services_analytika/src/run/device_readings.dart';
import 'package:fiber_services_analytika/src/run/live_run.dart';
import 'package:fiber_services_analytika/src/store/writers/run_writer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Follows the device for the runs: listens to the network, the battery,
/// the heat and the clock while the analytics run, reads the
/// app and the device once, and records the run of this launch.
///
/// Each change is written as it happens, and the time between two changes
/// is written by [flush] before each read, so no timer runs.
@internal
final class RunRecorder with WidgetsBindingObserver {
  /// How long a read of the device may take before the run goes on
  /// without it.
  static const Duration readTimeout = Duration(seconds: 3);

  /// Where the runs are written.
  final RunWriter store;

  /// What carries the network and the battery to the sessions and visits.
  final ContextTracker context;
  final AnalytikaDeviceSource _device;
  final DateTime Function() _now;
  final List<StreamSubscription<Object?>> _subscriptions = [];
  bool _isForeground;
  AnalytikaNetworkReading? _network;
  AnalytikaBatteryReading? _battery;
  AnalytikaThermalState? _thermal;
  Duration _utcOffset = clock.now().timeZoneOffset;
  String? _timeZone;
  List<String> _locales = const [];
  RunApp _app = RunApp(buildMode: AnalytikaBuildMode.current);
  RunDevice? _description;
  Future<void> _describing = Future<void>.value();
  bool _isDisposed = false;
  LiveRun? _run;

  /// The app as the system describes it, read once for the run and the
  /// sessions, `null` when the system gave nothing within [readTimeout].
  late final Future<AnalytikaAppReading?> app = _read(_device.app());

  /// A recorder writing to [store], feeding [context], reading the device
  /// from [_device] and the time from [_now], the app in the foreground when
  /// [_isForeground].
  RunRecorder({
    required this.store,
    required this.context,
    required this._device,
    required this._now,
    required this._isForeground,
  });

  /// The run being recorded, `null` before [open] and after [close].
  AnalytikaRunId? get runId => _run?.id;

  /// Completes once the app and the device are described.
  Future<void> get describing => _describing;

  /// Starts following the device and the languages.
  void start() {
    WidgetsBinding.instance.addObserver(this);
    _locales = _currentLocales();
    _subscriptions.addAll([
      _device.network.listen(_onNetwork, onError: _ignore),
      _device.battery.listen(_onBattery, onError: _ignore),
      _device.thermal.listen(_onThermal, onError: _ignore),
      _device.clockChanges.listen((_) => _onClockChange(), onError: _ignore),
    ]);
    _describing = _describe();
  }

  /// Starts the run of this launch, closing first the runs the system
  /// stopped. Does nothing while a run is recorded.
  void open() {
    if (_run != null) return;
    guardWrite(
      action: 'start the run',
      write: () {
        store.closeStopped();
        final now = _now();
        final battery = _battery;
        final network = _network;
        var start = RunStart(localTime: clock.now().toLocal(), utcOffset: _utcOffset, thermal: _thermal);
        if (battery != null) {
          start = start.withBattery(
            level: battery.level,
            isCharging: battery.isPluggedIn,
            isPowerSaving: battery.isPowerSaving,
          );
        }
        if (network != null) {
          start = start.withNetwork(kind: network.kind, isOnline: network.isOnline);
        }
        final id = store.insertRun(
          startedAt: now,
          isForeground: _isForeground,
          app: _app,
          device: _description ?? _describeDevice(),
          start: start,
        );
        _run = LiveRun(
          id: id,
          startedAt: now,
          start: start,
          isForeground: _isForeground,
          isCharging: battery?.isPluggedIn ?? false,
          isOffline: network != null && !network.isOnline,
        );
      },
    );
  }

  /// Ends the run as closed, with its totals up to now. Does nothing while
  /// no run is recorded.
  void close() {
    final run = _run;
    if (run == null) return;
    _write(changes: const []);
    guardWrite(
      action: 'end the run',
      write: () => store.end(id: run.id, at: _now(), ending: AnalytikaRunEnding.closed),
    );
    _run = null;
  }

  /// Writes the time that ran since the last write, telling no stream, so
  /// that a read sees the run up to now.
  void flush() => _write(changes: const [], isNotifying: false);

  /// Takes the app to the foreground when [isForeground], or to the
  /// background.
  void foregroundChanged(bool isForeground) {
    if (isForeground == _isForeground) return;
    _isForeground = isForeground;
    final run = _run;
    if (run != null) {
      run.lifecycleSwitches++;
      if (isForeground) {
        run.active.resume();
      } else {
        run.active.pause();
      }
      _write(
        changes: [LifecycleChanged(isForeground: isForeground, at: _now())],
      );
    }
    if (isForeground && clock.now().timeZoneOffset != _utcOffset) {
      _onClockChange();
    }
  }

  /// Stops following the device, waiting for its description so that it
  /// is not written to a closed database.
  ///
  /// The subscriptions are cancelled without waiting for their sources to
  /// clean up: in a widget test, waiting for a future of the root zone
  /// would resume the disposal outside of the fake time.
  Future<void> dispose() async {
    _isDisposed = true;
    WidgetsBinding.instance.removeObserver(this);
    for (final subscription in _subscriptions) {
      subscription.cancel().ignore();
    }
    _subscriptions.clear();
    await _describing;
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    final next = _currentLocales();
    if (listEquals(next, _locales)) return;
    _locales = next;
    if (_run != null) {
      _write(
        changes: [LocalesChanged(locales: next, at: _now())],
      );
    }
  }

  void _onNetwork(AnalytikaNetworkReading network) {
    final before = _network;
    _network = network;
    context.network(network);
    final run = _run;
    if (run == null) return;
    _fillStart(
      run: run,
      start: run.start.withNetwork(kind: network.kind, isOnline: network.isOnline),
    );
    if (before == null) {
      _keepOffline(run: run, network: network);
      _write(changes: const []);
      return;
    }
    if (before.kind == network.kind && before.isOnline == network.isOnline) {
      return;
    }
    run.networkChanges++;
    _keepOffline(run: run, network: network);
    _write(
      changes: [NetworkChanged(kind: network.kind, isOnline: network.isOnline, at: _now())],
    );
  }

  void _onBattery(AnalytikaBatteryReading battery) {
    final before = _battery;
    _battery = battery;
    context.battery(battery);
    final run = _run;
    if (run == null) return;
    _fillStart(
      run: run,
      start: run.start.withBattery(
        level: battery.level,
        isCharging: battery.isPluggedIn,
        isPowerSaving: battery.isPowerSaving,
      ),
    );
    if (before == null) {
      _keepCharging(run: run, battery: battery);
      return;
    }
    final now = _now();
    final changes = <RunChange>[];
    final level = battery.level;
    final previous = before.level;
    if (level != null && previous != null && level != previous) {
      changes.add(BatteryLevelChanged(level: level, at: now));
      if (level < previous && !before.isPluggedIn && !battery.isPluggedIn) {
        run.batteryConsumed += previous - level;
      }
    }
    if (before.isPluggedIn != battery.isPluggedIn) {
      _keepCharging(run: run, battery: battery);
      changes.add(ChargingChanged(isCharging: battery.isPluggedIn, at: now));
    }
    if (before.isPowerSaving != battery.isPowerSaving) {
      changes.add(PowerSavingChanged(isOn: battery.isPowerSaving, at: now));
    }
    if (changes.isNotEmpty) {
      _write(changes: changes);
    }
  }

  void _onThermal(AnalytikaThermalState thermal) {
    final before = _thermal;
    _thermal = thermal;
    final run = _run;
    if (run == null) return;
    _fillStart(run: run, start: run.start.withThermal(thermal));
    if (before != null && before != thermal) {
      _write(
        changes: [ThermalChanged(state: thermal, at: _now())],
      );
    }
  }

  /// Records a change of the time zone, or a time set by hand when the
  /// zone stayed the same, once the system told its zone.
  void _onClockChange() {
    final changedAt = _now();
    unawaited(
      _read(_device.region()).then((region) {
        if (_isDisposed) return;
        final offset = clock.now().timeZoneOffset;
        final zone = region?.timeZoneId ?? _timeZone;
        final isNewZone = offset != _utcOffset || zone != _timeZone;
        _utcOffset = offset;
        _timeZone = zone;
        if (_run == null) return;
        _write(
          changes: [
            if (isNewZone)
              TimeZoneChanged(utcOffset: offset, timeZone: zone, at: changedAt)
            else
              ClockChanged(utcOffset: offset, at: changedAt),
          ],
        );
      }),
    );
  }

  void _keepOffline({required LiveRun run, required AnalytikaNetworkReading network}) {
    if (network.isOnline) {
      run.offline.pause();
    } else {
      run.offline.resume();
    }
  }

  void _keepCharging({required LiveRun run, required AnalytikaBatteryReading battery}) {
    if (battery.isPluggedIn) {
      run.charging.resume();
    } else {
      run.charging.pause();
    }
  }

  /// Keeps [start] as the start of [run] and writes it when it filled a
  /// field the start was missing: the `with` methods of [RunStart] only
  /// fill the fields still unknown, so a longer JSON means a new field.
  void _fillStart({required LiveRun run, required RunStart start}) {
    if (start.toJson().length == run.start.toJson().length) return;
    run.start = start;
    guardWrite(
      action: 'write the start of the run',
      write: () => store.writeStart(id: run.id, start: start),
    );
  }

  void _write({required List<RunChange> changes, bool isNotifying = true}) {
    final run = _run;
    if (run == null) return;
    final now = _now();
    guardWrite(
      action: 'write the run',
      write: () => store.record(
        id: run.id,
        at: now,
        isForeground: _isForeground,
        totals: run.totalsAt(now),
        changes: changes,
        isNotifying: isNotifying,
      ),
    );
  }

  Future<void> _describe() async {
    final hardware = _read(_device.hardware());
    final cpu = _read(_device.cpu());
    final memory = _read(_device.memory());
    final storage = _read(_device.storage());
    final region = _read(_device.region());
    final appInfo = await app;
    final zone = (await region)?.timeZoneId;
    if (zone != null && zone.isNotEmpty) {
      _timeZone = zone;
    }
    _app = RunApp(
      name: nonEmpty(appInfo?.name),
      packageName: nonEmpty(appInfo?.packageName),
      version: nonEmpty(appInfo?.version),
      buildNumber: nonEmpty(appInfo?.buildNumber),
      buildMode: AnalytikaBuildMode.current,
    );
    final description = _describeDevice(
      DeviceReadings(hardware: await hardware, cpu: await cpu, memory: await memory, storage: await storage),
    );
    _description = description;
    final run = _run;
    if (_isDisposed || run == null) return;
    guardWrite(
      action: 'describe the run',
      write: () => store.describe(id: run.id, app: _app, device: description),
    );
  }

  RunDevice _describeDevice([DeviceReadings readings = const DeviceReadings()]) =>
      readings.describe(dispatcher: WidgetsBinding.instance.platformDispatcher, locales: _locales, timeZone: _timeZone);

  static List<String> _currentLocales() => [
    for (final locale in WidgetsBinding.instance.platformDispatcher.locales) locale.toLanguageTag(),
  ];

  static Future<T?> _read<T extends Object>(Future<T?> value) =>
      value.timeout(readTimeout, onTimeout: () => null).catchError((Object _) => null);

  static void _ignore(Object error) {}
}
