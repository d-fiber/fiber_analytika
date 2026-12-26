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
import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/read_harness.dart';
import '../support/sample_events.dart';

/// The steps of the plan SQLite chooses for [sql].
List<String> _planOf(String sql) =>
    readDatabase.select('EXPLAIN QUERY PLAN $sql').map((row) => row['detail'] as String).toList();

/// Tracks [count] events, one cart in ten, the rest products.
void _track(int count) {
  for (var i = 0; i < count; i++) {
    trackEvent(i % 10 == 0 ? const CartPaid(items: 1, method: PaymentMethod.card) : const ProductAdded());
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Analytika.dispose);

  test('a new database holds the tables, the views and the indexes of '
      'the last version of the history', () async {
    // Arrange
    await startRecording();

    // Act
    final names = readDatabase
        .select("SELECT name FROM sqlite_master WHERE name LIKE 'analytika_%'")
        .map((row) => row['name'] as String)
        .toList();

    // Assert
    expect(Database.versionOf(AnalytikaTables.module.name), 4);
    expect(
      names,
      containsAll([
        'analytika_event_lines',
        'analytika_interaction_lines',
        'analytika_events_name_index',
        'analytika_interactions_kind_target_source_target_visit_id_index',
        'analytika_runs',
        'analytika_run_changes_run_id_id_index',
        'analytika_visit_sections',
        'analytika_visit_scrolls',
        'analytika_screen_visits_screen_index',
        'analytika_sessions_run_id_index',
      ]),
    );
  });

  test('the events of a name are read through an index', () async {
    // Arrange
    await startRecording();

    // Act
    final plan = _planOf(
      'SELECT 1 FROM "analytika_event_lines" AS "t0" '
      "WHERE \"t0\".\"name\" IN ('a') ORDER BY \"t0\".\"id\" DESC LIMIT 20",
    );

    // Assert
    expect(plan.join(), contains('analytika_events_name_index'));
  });

  test('the interactions of a kind are counted through an index', () async {
    // Arrange
    await startRecording();

    // Act
    final plan = _planOf(
      'SELECT count(*) FROM "analytika_interactions" AS "t0" '
      "WHERE \"t0\".\"kind\" = 'rageTap'",
    );

    // Assert
    expect(
      plan.join(),
      contains(
        'COVERING INDEX '
        'analytika_interactions_kind_target_source_target_visit_id_index',
      ),
    );
  });

  test('the visits of a screen are read through an index', () async {
    // Arrange
    await startRecording();

    // Act
    final plan = _planOf(
      'SELECT COUNT(*), SUM(visible_ms) FROM analytika_screen_visits '
      "WHERE screen = '/'",
    );

    // Assert
    expect(plan.join(), contains('analytika_screen_visits_screen_index'));
  });

  test('the sections of a screen are read through the visits of the screen', () async {
    // Arrange
    await startRecording();

    // Act
    final plan = _planOf(
      'SELECT sections.name, COUNT(*) FROM analytika_visit_sections AS '
      'sections JOIN analytika_screen_visits AS visits ON visits.id = '
      "sections.visit_id WHERE visits.screen = '/' GROUP BY sections.name",
    );

    // Assert
    expect(plan.join(), contains('analytika_screen_visits_screen_index'));
    expect(plan.join(), contains('sqlite_autoindex_analytika_visit_sections_1 (visit_id=?)'));
  });

  test('the timeline of a run is read through an index', () async {
    // Arrange
    await startRecording();

    // Act
    final plan = _planOf(
      'SELECT "t0"."at", "t0"."kind", "t0"."value" '
      'FROM "analytika_run_changes" AS "t0" WHERE "t0"."run_id" = 1 '
      'ORDER BY "t0"."id" ASC',
    );

    // Assert
    expect(plan.join(), contains('analytika_run_changes_run_id_id_index'));
    expect(plan.join(), isNot(contains('TEMP B-TREE')));
  });

  test('twenty thousand events are paged and counted within a generous '
      'budget', () async {
    // Arrange
    await startRecording();
    _track(20000);
    final stopwatch = Stopwatch()..start();

    // Act
    var request = const EventPageRequest(size: 500);
    var read = 0;
    while (true) {
      final page = Analytika.events.page(request).value;
      read += page.events.length;
      final next = page.next;
      if (next == null) break;
      request = next;
    }
    final carts = Analytika.events.name(CartPaid.eventName).count.value;
    final indicators = Analytika.reports.indicators.value;

    // Assert
    expect(read, 20000);
    expect(carts, 2000);
    expect(indicators.eventCounts[CartPaid.eventName], 2000);
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 5)));
  });

  test('a stream of the events is not read again after other writes', () async {
    // Arrange
    await startRecording();
    final heard = Heard(Analytika.events.count.stream);
    await settle();
    final stopwatch = Stopwatch()..start();

    // Act
    for (var burst = 0; burst < 200; burst++) {
      for (var i = 0; i < 5; i++) {
        Analytika.interactions.retried(const AnalytikaId('reload'));
      }
      await settle();
    }

    // Assert
    expect(heard.values, [0]);
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 2)));
    await heard.cancel();
  });

  test('a stream reads once per burst, however long the burst', () async {
    // Arrange
    await startRecording();
    final heard = Heard(Analytika.events.count.stream);
    await settle();

    // Act
    for (var burst = 0; burst < 10; burst++) {
      _track(1000);
      await settle();
    }

    // Assert
    expect(heard.values, [0, for (var burst = 1; burst <= 10; burst++) burst * 1000]);
    await heard.cancel();
  });
}
