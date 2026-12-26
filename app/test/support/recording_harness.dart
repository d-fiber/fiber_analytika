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

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:flutter/widgets.dart';
import 'package:sqlite3/sqlite3.dart';

Database? _database;
AnalytikaDaos? _daos;
AnalytikaFeed? _feed;
MonotonicClock? _time;
_Lifecycle? _lifecycle;
int _sessions = 0;

/// The database the recording writes to.
Database get recordingDatabase => _database ?? (throw StateError('Not recording.'));

/// The DAOs of the recording, to read what was written.
AnalytikaDaos get recordingDaos => _daos ?? (throw StateError('Not recording.'));

/// Starts the sessions a test of the app records in, standing for the
/// services: the database opened, the `ScreenRecords` handed to the app
/// through `AnalytikaLink`, and one session started, as
/// `Analytika.initialize()` does.
///
/// The app never starts sessions itself, and its tests have no services:
/// this harness does what the services do with the foundation alone, so
/// that the visits, the taps and the scrolls the capture writes can be
/// read back from the rows.
///
/// ```dart
/// await startRecordingForTest();
/// await tester.pumpWidget(trackedApp(home: const Text('Home')));
/// expect(recordedVisits().single.screen, const ScreenName('/'));
/// await stopRecordingForTest();
/// ```
///
/// It sets up [database], a new one in memory by default, and starts a
/// session unless [isSessionStarted] is `false`.
Future<void> startRecordingForTest({Database? database, bool isSessionStarted = true}) async {
  final opened = database ?? sqlite3.openInMemory();
  final daos = AnalytikaDaos();
  await daos.initialize(database: opened);
  final feed = AnalytikaFeed();
  final time = MonotonicClock();
  _database = opened;
  _daos = daos;
  _feed = feed;
  _time = time;
  _sessions = 0;
  _lifecycle = _Lifecycle()..start();
  AnalytikaLink.initialize(
    records: DaoScreenRecords(daos: daos, feed: feed, context: () => const AnalytikaContext()),
    time: time,
    isForeground: true,
  );
  if (isSessionStarted) {
    startTestSession(arrival: ScreenArrival.push);
  }
  AnalytikaLink.start();
}

/// Starts a session arrived by [arrival], as a return to the app does.
void startTestSession({ScreenArrival arrival = ScreenArrival.resume}) {
  final daos = recordingDaos;
  final time = _time!;
  final now = time.now();
  final number = ++_sessions;
  final id = daos.sessions.insert(
    number: number,
    startedAt: now,
    entrySource: EntrySource.unknown,
    buildMode: AnalytikaBuildMode.current,
    context: daos.contexts.rowOf(const AnalytikaContext()),
  );
  AnalytikaLink.startSession(
    session: LiveSession(id: id, startedAt: now, isLaunch: number == 1, isForeground: AnalytikaLink.isForeground),
    arrival: arrival,
    now: now,
  );
}

/// Ends the session being recorded as [exit], as a long background
/// does.
void endTestSession({ScreenExit exit = ScreenExit.sessionEnd}) {
  final session = AnalytikaLink.session;
  final time = _time;
  if (session == null || time == null) return;
  final now = time.now();
  AnalytikaLink.endSession(exit: exit, at: now);
  recordingDaos.sessions.touch(id: session.id, endedAt: now, activeTime: session.clock.elapsed);
}

/// Ends the session, as `Analytika.dispose()` does, and closes the
/// database.
Future<void> stopRecordingForTest() => _close(true);

/// Closes the database without ending anything, as the system does when it
/// kills the app.
Future<void> abandonRecordingForTest() => _close(false);

Future<void> _close(bool isEnding) async {
  if (_daos == null) return;
  AnalytikaLink.stop();
  if (isEnding) {
    endTestSession();
  }
  AnalytikaLink.dispose();
  _lifecycle?.stop();
  _feed?.close();
  await _daos?.dispose();
  _daos = null;
  _feed = null;
  _time = null;
  _lifecycle = null;
}

/// The session being recorded.
SessionId currentSession() => AnalytikaLink.session?.id ?? (throw StateError('No session.'));

/// The latest session written, whether it is recorded or ended.
SessionId latestSession() => recordingDaos.sessions.latestFirst(limit: 1).first.id;

/// How many sessions were written.
int recordedSessionCount() => recordingDaos.sessions.all.count();

/// The rows of [table], each a map of its columns.
List<Map<String, Object?>> rawRows(String table) => recordingDatabase
    .select('SELECT * FROM $table')
    .map((row) => {for (final column in row.keys) column: row[column]})
    .toList();

/// Follows the state of the app as the services do: the visit on top
/// stops counting in the background, and is written as the app leaves.
final class _Lifecycle with WidgetsBindingObserver {
  bool _isForeground = true;

  void start() => WidgetsBinding.instance.addObserver(this);

  void stop() => WidgetsBinding.instance.removeObserver(this);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isForeground = switch (state) {
      AppLifecycleState.resumed || AppLifecycleState.inactive => true,
      AppLifecycleState.hidden || AppLifecycleState.paused || AppLifecycleState.detached => false,
    };
    if (isForeground == _isForeground) return;
    _isForeground = isForeground;
    final session = AnalytikaLink.session;
    if (isForeground) {
      session?.clock.resume();
      AnalytikaLink.foreground(true);
      return;
    }
    session?.clock.pause();
    AnalytikaLink.foreground(false);
    AnalytikaLink.flush();
    AnalytikaLink.flush(isNotifying: true);
    if (session != null) {
      final time = _time!;
      recordingDaos.sessions.touch(id: session.id, endedAt: time.now(), activeTime: session.clock.elapsed);
    }
  }
}

/// Every row of every table of the analytics, as text, to check that
/// nothing the user typed was written.
String everythingRecorded() {
  final tables = recordingDatabase.select(
    "SELECT name FROM sqlite_master WHERE type = 'table' "
    "AND name LIKE 'analytika_%'",
  );
  return tables.map((table) => rawRows(table['name'] as String).toString()).toList().join('\n');
}

/// [read] of the rows now, then again each time the screens write to the
/// visits, without repeating a value, as the reads of the services follow
/// what the app writes.
Stream<T> streamRecorded<T>(T Function() read) {
  final feed = _feed ?? (throw StateError('Not recording.'));
  late final StreamController<T> controller;
  var isSet = false;
  T? last;
  void emit() {
    final value = read();
    if (isSet && value == last) return;
    isSet = true;
    last = value;
    controller.add(value);
  }

  final listener = _Changes(emit);
  controller = StreamController<T>(
    onListen: () {
      emit();
      feed.add(listener);
    },
    onCancel: () {
      feed.remove(listener);
      return controller.close();
    },
  );
  return controller.stream;
}

/// Calls [_onChange] when the visits are written.
final class _Changes implements FeedListener {
  final void Function() _onChange;

  _Changes(this._onChange);

  @override
  void changed(AnalytikaTableSet changed) {
    if (changed.overlaps(AnalytikaTableSet.of([AnalytikaTable.visits]))) {
      _onChange();
    }
  }

  @override
  void close() {}
}
