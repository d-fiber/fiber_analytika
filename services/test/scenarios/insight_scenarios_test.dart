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

import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:fiber_services_analytika/src/analytika_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_clock.dart';
import '../support/read_harness.dart';
import '../support/seed_screens.dart';

/// The steps of the plan SQLite chooses for [sql], joined.
String _planOf(String sql) =>
    [for (final row in readDatabase.select('EXPLAIN QUERY PLAN $sql')) row['detail'] as String].join(' | ');

/// Writes [sessions] sessions of [visits] visits each straight to the
/// database, their screens taken in turn from five, as a year of use
/// would leave them.
void _seedPaths({required int sessions, required int visits}) {
  final now = DateTime.now().toUtc().microsecondsSinceEpoch;
  final insertSession = readDatabase.prepare(
    'INSERT INTO analytika_sessions (number, started_at, active_ms, '
    "entry_source, build_mode) VALUES (?, ?, 0, 'unknown', 'release')",
  );
  final insertVisit = readDatabase.prepare(
    'INSERT INTO analytika_screen_visits (session_id, screen, position, '
    'depth, arrival, opened_at, closed_at, exit, active_ms, visible_ms) '
    "VALUES (?, ?, ?, 1, 'push', ?, ?, 'covered', 0, 0)",
  );
  readDatabase.execute('BEGIN');
  for (var s = 0; s < sessions; s++) {
    insertSession.execute([s + 1, now]);
    final id = readDatabase.lastInsertRowId;
    for (var v = 0; v < visits; v++) {
      insertVisit.execute([id, '/screen${(s + v * v) % 5}', v + 1, now, now]);
    }
  }
  readDatabase.execute('COMMIT');
  insertSession.close();
  insertVisit.close();
}

/// Shows [screen] on top.
void _show(String screen) => seedScreen(screen: ScreenName(screen));

/// Records a tap of [kind] at [x], [y].
void _tap({required double x, required double y, InteractionKind kind = InteractionKind.tap}) => AnalytikaState.record(
  InteractionDraft(
    kind: kind,
    target: const AnalytikaTarget(label: 'pay', source: TargetSource.id),
    x: x,
    y: y,
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Analytika.dispose);

  group('plans', () {
    setUp(startRecording);

    test('the paths are read through the covering index of the sessions', () {
      // Arrange
      const sql =
          'SELECT "t0"."session_id", "t0"."screen" '
          'FROM "analytika_screen_visits" AS "t0" '
          'ORDER BY "t0"."session_id" ASC, "t0"."position" ASC';

      // Act
      final plan = _planOf(sql);

      // Assert
      expect(plan, contains('COVERING INDEX analytika_screen_visits_session_id_position_screen_index'));
      expect(plan, isNot(contains('TEMP B-TREE')));
    });

    test('the next screens are found through the screen, then the path', () {
      // Arrange
      const sql =
          'SELECT other.screen, COUNT(*) FROM analytika_screen_visits AS visit '
          'JOIN analytika_screen_visits AS other '
          'ON other.session_id = visit.session_id '
          'AND other.position = visit.position + 1 '
          "WHERE visit.screen = '/' AND other.screen != visit.screen "
          'GROUP BY other.screen';

      // Act
      final plan = _planOf(sql);

      // Assert
      expect(plan, contains('analytika_screen_visits_screen_index'));
      expect(plan, contains('COVERING INDEX analytika_screen_visits_session_id_position_screen_index'));
    });

    test('the last visit of each session is found in the covering index', () {
      // Arrange
      const sql =
          'SELECT visits.screen, visits.exit, COUNT(*) '
          'FROM analytika_screen_visits AS visits '
          'JOIN (SELECT session_id, MAX(position) AS last '
          'FROM analytika_screen_visits '
          'WHERE session_id IS NOT 1 GROUP BY session_id) AS ends '
          'ON visits.session_id = ends.session_id '
          'AND visits.position = ends.last GROUP BY visits.screen, visits.exit';

      // Act
      final plan = _planOf(sql);

      // Assert
      expect(plan, contains('COVERING INDEX analytika_screen_visits_session_id_position_screen_index'));
    });

    test('a heatmap is read by the key of its screen', () {
      // Arrange
      const sql =
          'SELECT "t0"."cell", "t0"."taps" FROM "analytika_heatmap" AS "t0" '
          'WHERE "t0"."screen" = \'/\'';

      // Act
      final plan = _planOf(sql);

      // Assert
      expect(plan, contains('USING PRIMARY KEY (screen=?)'));
    });

    test('the steps of a replay are read through the index of the session', () {
      // Arrange
      const sql =
          'SELECT "t0"."at" FROM "analytika_replay" AS "t0" '
          'WHERE "t0"."session_id" = 1 ORDER BY "t0"."id" ASC';

      // Act
      final plan = _planOf(sql);

      // Assert
      expect(plan, contains('analytika_replay_session_id_id_index'));
      expect(plan, isNot(contains('TEMP B-TREE')));
    });

    test('the last taps are read backwards without a sort', () {
      // Arrange
      const sql =
          'SELECT "t0"."at" FROM "analytika_tap_lines" AS "t0" '
          'ORDER BY "t0"."id" DESC LIMIT 10';

      // Act
      final plan = _planOf(sql);

      // Assert
      expect(plan, isNot(contains('TEMP B-TREE')));
      expect(plan, isNot(contains('kind_target_source_target_visit_id_index')));
    });

    test('the frustration of a screen is read through its index', () {
      // Arrange
      const sql =
          'SELECT COUNT(*), SUM(ping_pong) FROM analytika_screen_visits '
          "WHERE screen = '/'";

      // Act
      final plan = _planOf(sql);

      // Assert
      expect(plan, contains('analytika_screen_visits_screen_index'));
    });
  });

  group('budgets', () {
    test('the journeys of ten thousand sessions are read within a generous '
        'budget', () async {
      // Arrange
      await startRecording();
      _seedPaths(sessions: 10000, visits: 10);
      final watch = Stopwatch()..start();

      // Act
      final journeys = Analytika.reports.journeys(const JourneyQuery()).value;
      final read = watch.elapsed;
      final next = Analytika.reports.nextScreens(const ScreenName('/screen0')).value;
      final exits = Analytika.reports.exits.value;
      final all = watch.elapsed;

      // Assert
      debugPrint(
        '10k sessions, 100k visits: journeys ${read.inMilliseconds} ms, '
        'with next screens and exits ${all.inMilliseconds} ms',
      );
      expect(journeys, hasLength(JourneyQuery.defaultLimit));
      expect(next, isNotEmpty);
      expect(exits.fold(0, (sum, exit) => sum + exit.sessions), 10000);
      expect(read, lessThan(const Duration(seconds: 2)));
      expect(all, lessThan(const Duration(seconds: 4)));
    });

    test('a hundred thousand taps keep their heatmap within a generous '
        'budget', () async {
      // Arrange
      await startRecording();
      _show('/');
      final watch = Stopwatch()..start();

      // Act
      for (var i = 0; i < 100000; i++) {
        _tap(
          x: (i % 97) / 97,
          y: (i % 89) / 89,
          kind: switch (i % 10) {
            0 => InteractionKind.deadTap,
            _ => InteractionKind.tap,
          },
        );
      }
      final written = watch.elapsed;
      watch.reset();
      final heatmap = Analytika.screens.heatmap(const ScreenName('/')).value;
      final read = watch.elapsed;
      watch.reset();
      Analytika.sessions.clearBefore(DateTime.utc(2000));
      AnalytikaState.requireRecorder().store.insights.rebuildHeatmaps();
      final rebuilt = watch.elapsed;

      // Assert
      debugPrint(
        '100k taps: written ${written.inMilliseconds} ms '
        '(${written.inMicroseconds ~/ 100000} µs each), heatmap read '
        '${read.inMicroseconds} µs, rebuilt ${rebuilt.inMilliseconds} ms',
      );
      expect(heatmap.taps.total, 90000);
      expect(heatmap.deadTaps.total, 10000);
      expect(Analytika.screens.heatmap(const ScreenName('/')).value, heatmap);
      expect(read, lessThan(const Duration(milliseconds: 50)));
      expect(rebuilt, lessThan(const Duration(seconds: 2)));
    });

    test('the replay of a two hour session is read within a generous '
        'budget', () async {
      // Arrange
      final time = FakeClock(DateTime(2026, 11, 2, 10));
      await withClock(time.clock, () async {
        await startRecording();
        for (var second = 0; second < 7200; second++) {
          if (second % 60 == 0) {
            _show('/screen${second ~/ 60 % 7}');
          }
          _tap(x: 0.5, y: 0.5);
          time.advance(const Duration(seconds: 1));
        }
      });
      final watch = Stopwatch()..start();

      // Act
      final replay = Analytika.sessions.replay(Analytika.sessions.currentId!).value;
      final read = watch.elapsed;

      // Assert
      debugPrint(
        '2 h session, ${replay.length} steps: replay read '
        '${read.inMilliseconds} ms',
      );
      expect(replay.whereType<ReplayTap>(), hasLength(7200));
      expect(replay.whereType<ReplayScreenEntered>(), hasLength(120));
      expect(read, lessThan(const Duration(seconds: 1)));
    });

    test('a replay stops writing its steps at its limit', () async {
      // Arrange
      await startRecording();
      final time = FakeClock(DateTime(2026, 11, 2, 10));

      // Act
      await withClock(time.clock, () async {
        for (var visit = 0; visit < 21; visit++) {
          _show('/screen$visit');
          final sections = [for (var i = 0; i < 500; i++) SectionName('s$visit-$i')];
          time.advance(SectionOptions.defaultSeenAfter);
          seedSections(sections);
        }
      });

      // Assert
      final rows = readDatabase.select('SELECT COUNT(*) AS count FROM analytika_replay');
      expect(rows.first['count'], ReplayEvent.limit);
    });
  });

  test('the typed tables keep every table and column the analytics '
      'kept before them', () async {
    // Arrange
    await startRecording();
    const columns = {
      'analytika_settings': ['key', 'value'],
      'analytika_contexts': ['id', 'json'],
      'analytika_sessions': [
        'id',
        'number',
        'started_at',
        'ended_at',
        'active_ms',
        'entry_source',
        'cold_start_ms',
        'since_previous_ms',
        'app_version',
        'build_mode',
        'context_id',
        'run_id',
      ],
      'analytika_screen_visits': [
        'id',
        'session_id',
        'screen',
        'position',
        'depth',
        'arguments',
        'arrival',
        'opened_at',
        'closed_at',
        'exit',
        'active_ms',
        'first_frame_ms',
        'max_scroll',
        'frames',
        'janky_frames',
        'worst_frame_us',
        'context_id',
        'visible_ms',
        'taps',
        'dead_taps',
        'rage_taps',
        'fields_focused',
        'keyboard_shows',
        'snack_bars',
        'field_errors',
        'slow_frames',
        'sections_seen',
        'first_interaction_ms',
        'parameters',
        'errors_shown',
        'ping_pong',
        'stable_render_ms',
      ],
      'analytika_interactions': [
        'id',
        'session_id',
        'visit_id',
        'at',
        'kind',
        'target',
        'target_source',
        'x',
        'y',
        'amount',
        'detail',
      ],
      'analytika_events': ['id', 'session_id', 'visit_id', 'at', 'name', 'fields'],
      'analytika_event_firsts': ['name', 'at'],
      'analytika_runs': [
        'id',
        'started_at',
        'ended_at',
        'ending',
        'last_seen_at',
        'is_foreground',
        'app',
        'device',
        'start',
        'active_ms',
        'battery_consumed',
        'charging_ms',
        'network_changes',
        'offline_ms',
        'lifecycle_switches',
      ],
      'analytika_run_changes': ['id', 'run_id', 'at', 'kind', 'value'],
      'analytika_visit_sections': ['visit_id', 'name', 'first_visible_ms', 'seen_ms', 'visible_ms', 'seen_order'],
      'analytika_visit_scrolls': ['visit_id', 'scrollable', 'max_percent'],
      'analytika_days': ['day', 'sessions', 'launches'],
      'analytika_features': ['kind', 'name', 'uses', 'sessions', 'first_at', 'last_at', 'last_session'],
      'analytika_feature_uses': ['session_id', 'kind', 'name', 'uses', 'first_at', 'last_at'],
      'analytika_heatmap': ['screen', 'cell', 'taps', 'dead_taps', 'rage_taps'],
      'analytika_replay': ['id', 'session_id', 'at', 'kind', 'name', 'amount'],
    };

    // Act
    final kept = {
      for (final table in columns.keys)
        table: {
          for (final row in readDatabase.select('SELECT name FROM pragma_table_info(?)', [table]))
            row['name'] as String,
        },
    };

    // Assert
    for (final MapEntry(key: table, value: names) in columns.entries) {
      expect(kept[table], containsAll(names), reason: table);
    }
  });

  test('the export holds the insights and never a text', () async {
    // Arrange
    await startRecording();
    _show('/');
    _tap(x: 0.2, y: 0.3);

    // Act
    final json = jsonDecode(Analytika.share.toJson()) as Map<String, Object?>;

    // Assert
    expect(json['version'], 4);
    expect(json['usage'], isA<Map<String, Object?>>());
    expect(json['adoption'], hasLength(1));
    final heatmap = (json['heatmaps']! as List<Object?>).single! as Map;
    expect(heatmap['screen'], '/');
    expect((heatmap['cells']! as List<Object?>).single, {
      'cell': 12 * TapHeatmap.columns + 4,
      'taps': 1,
      'deadTaps': 0,
      'rageTaps': 0,
    });
    final session = (json['sessions']! as List<Object?>).single! as Map;
    final replay = session['replay']! as List<Object?>;
    expect(replay.map((event) => (event! as Map)['type']), ['screenEntered', 'tap']);
    expect(jsonEncode(json), isNot(contains('"text"')));
  });
}
