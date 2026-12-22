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
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:fiber_services_analytika/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' hide Database;

import '../support/analytika_matchers.dart';
import '../support/fake_clock.dart';
import '../support/fake_device_source.dart';
import '../support/sample_events.dart';
import '../support/seed_screens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory folder;
  late String path;
  late FakeClock time;

  Future<void> initialize({AnalytikaOptions options = const AnalytikaOptions(), String version = '1.4.0'}) =>
      startAnalytikaForTest(options: options, database: sqlite3.open(path), device: FakeDeviceSource(version));

  Future<T> at<T>(Future<T> Function() body) => withClock(time.clock, body);

  void show(String screen) => seedScreen(screen: ScreenName(screen));

  setUp(() {
    folder = Directory.systemTemp.createTempSync('analytika_test');
    path = p.join(folder.path, 'app.sqlite');
    time = FakeClock(DateTime(2026, 11, 2, 10));
  });

  tearDown(() async {
    await Analytika.dispose();
    folder.deleteSync(recursive: true);
  });

  test('initialize alone records, with no consent to ask', () async {
    // Arrange
    await at(initialize);

    // Act
    await at(() async {
      show('/home');
      trackEvent(const CartPaid(items: 2, method: PaymentMethod.card));
    });

    // Assert
    final session = Analytika.sessions.all.value.single;
    expect(Analytika.sessions.currentId, session.id);
    expect(session.number, 1);
    expect(session.entrySource, EntrySource.unknown);
    expect(Analytika.screens.visits(session.id).value.single.screen, const ScreenName('/home'));
    expect(Analytika.events.ofSession(session.id).value.single.name, CartPaid.eventName);
  });

  test('each launch records a session of its own', () async {
    // Arrange
    await at(initialize);
    await Analytika.dispose();

    // Act
    await at(initialize);

    // Assert
    expect(Analytika.sessions.all.value, hasLength(2));
    expect(Analytika.reports.indicators.value.sessionCount, 2);
  });

  test('the sessions older than the retention of 30 days are deleted at start', () async {
    // Arrange
    await at(initialize);
    await Analytika.dispose();
    time.advance(const Duration(days: 31));

    // Act
    await at(initialize);

    // Assert
    final sessions = Analytika.sessions.all.value;
    expect(sessions, hasLength(1));
    expect(sessions.single.number, 2);
    expect(Analytika.reports.indicators.value.sessionCount, 2);
    expect(Analytika.reports.indicators.value.firstLaunchAt, DateTime(2026, 11, 2, 10).toUtc());
  });

  test('the sessions of the last 30 days are kept at start', () async {
    // Arrange
    await at(initialize);
    await Analytika.dispose();
    time.advance(const Duration(days: 29));

    // Act
    await at(initialize);

    // Assert
    expect(Analytika.sessions.all.value.map((session) => session.number), [2, 1]);
  });

  test('a retention above 30 days still deletes the sessions older than 30 days', () async {
    // Arrange
    await at(initialize);
    await Analytika.dispose();
    time.advance(const Duration(days: 31));

    // Act
    await at(() => initialize(options: const AnalytikaOptions(retentionDays: 90)));

    // Assert
    expect(Analytika.sessions.all.value.single.number, 2);
  });

  test('a shorter retention deletes more', () async {
    // Arrange
    await at(initialize);
    await Analytika.dispose();
    time.advance(const Duration(days: 8));

    // Act
    await at(() => initialize(options: const AnalytikaOptions(retentionDays: 7)));

    // Assert
    expect(Analytika.sessions.all.value.single.number, 2);
  });

  test('a shorter retention keeps the sessions within it at start', () async {
    // Arrange
    await at(initialize);
    await Analytika.dispose();
    time.advance(const Duration(days: 6));

    // Act
    await at(() => initialize(options: const AnalytikaOptions(retentionDays: 7)));

    // Assert
    expect(Analytika.sessions.all.value.map((session) => session.number), [2, 1]);
  });

  test('a session keeps the version of the app and the first one', () async {
    // Arrange
    await at(initialize);
    await waitForAnalytikaDescription();
    await Analytika.dispose();

    // Act
    await at(() => initialize(version: '1.5.0'));
    await waitForAnalytikaDescription();

    // Assert
    final indicators = Analytika.reports.indicators.value;
    expect(indicators.firstVersion, '1.4.0');
    expect(indicators.currentVersion, '1.5.0');
    expect(Analytika.sessions.all.value.first.appVersion, '1.5.0');
  });

  test('a session knows the time since the previous one', () async {
    // Arrange
    await at(initialize);
    time.advance(const Duration(minutes: 5));
    await at(Analytika.dispose);
    time.advance(const Duration(hours: 2));

    // Act
    await at(initialize);

    // Assert
    final latest = Analytika.sessions.all.value.first;
    expect(latest.sincePrevious, const Duration(hours: 2));
    expect(Analytika.sessions.all.value.last.sincePrevious, isNull);
  });

  test('the entry source set by the app is kept', () async {
    // Arrange
    await at(initialize);

    // Act
    Analytika.sessions.setEntrySource(EntrySource.notification);

    // Assert
    expect(Analytika.sessions.all.value.single.entrySource, EntrySource.notification);
  });

  test('a custom event keeps its typed fields and its screen', () async {
    // Arrange
    await at(initialize);
    await at(() async {
      show('/cart');
    });

    // Act
    await at(() async => trackEvent(const CartPaid(items: 3, method: PaymentMethod.card)));

    // Assert
    final event = Analytika.events.ofSession(Analytika.sessions.currentId!).value.single;
    expect(event.name, CartPaid.eventName);
    expect(event.fields, {'items': 3, 'method': 'card'});
    expect(event.screen, const ScreenName('/cart'));
  });

  test('the errors, retries and searches reported by the app are kept', () async {
    // Arrange
    await at(initialize);
    await at(() async {
      show('/search');
    });

    // Act
    await at(() async {
      Analytika.interactions.errorShown(const AnalytikaId('offline'));
      Analytika.interactions.retried(const AnalytikaId('reload'));
      Analytika.interactions.searched(queryLength: 6, resultCount: 12);
    });

    // Assert
    final interactions = Analytika.interactions.ofSession(Analytika.sessions.currentId!).value;
    expect(interactions[0], isA<ErrorShownInteraction>());
    expect((interactions[1] as RetryInteraction).action, const AnalytikaId('reload'));
    final search = interactions[2] as SearchInteraction;
    expect(search.queryLength, 6);
    expect(search.resultCount, 12);
    expect(search.screen, const ScreenName('/search'));
  });

  test('the time to the first key event is kept while the first session is', () async {
    // Arrange
    await at(initialize);
    time.advance(const Duration(minutes: 3));
    await at(() async => trackEvent(const CartPaid(items: 1, method: PaymentMethod.cash)));
    await Analytika.dispose();
    time.advance(const Duration(days: 29));

    // Act
    await at(initialize);

    // Assert
    expect(Analytika.reports.timeToFirst(CartPaid.eventName).value, const Duration(minutes: 3));
  });

  test('the time to the first key event goes with the first session at the launch after 30 days', () async {
    // Arrange
    await at(initialize);
    time.advance(const Duration(minutes: 3));
    await at(() async => trackEvent(const CartPaid(items: 1, method: PaymentMethod.cash)));
    await Analytika.dispose();
    time.advance(const Duration(days: 31));

    // Act
    await at(initialize);
    await at(() async => trackEvent(const CartPaid(items: 2, method: PaymentMethod.cash)));

    // Assert
    expect(Analytika.reports.timeToFirst(CartPaid.eventName).value, isNull);
    expect(Analytika.reports.indicators.value.firstLaunchAt, DateTime(2026, 11, 2, 10).toUtc());
  });

  test('a retention of 7 days deletes the time to the first key event at the launch after 8 days', () async {
    // Arrange
    const options = AnalytikaOptions(retentionDays: 7);
    await at(() => initialize(options: options));
    await at(() async => trackEvent(const CartPaid(items: 1, method: PaymentMethod.cash)));
    await Analytika.dispose();
    time.advance(const Duration(days: 8));

    // Act
    await at(() => initialize(options: options));

    // Assert
    expect(Analytika.reports.timeToFirst(CartPaid.eventName).value, isNull);
  });

  test('a retention of 7 days keeps the time to the first key event at the launch after 6 days', () async {
    // Arrange
    const options = AnalytikaOptions(retentionDays: 7);
    await at(() => initialize(options: options));
    await at(() async => trackEvent(const CartPaid(items: 1, method: PaymentMethod.cash)));
    await Analytika.dispose();
    time.advance(const Duration(days: 6));

    // Act
    await at(() => initialize(options: options));

    // Assert
    expect(Analytika.reports.timeToFirst(CartPaid.eventName).value, Duration.zero);
  });

  test('the export gives the sessions with what they hold', () async {
    // Arrange
    await at(initialize);
    await at(() async {
      show('/home');
      trackEvent(const CartPaid(items: 3, method: PaymentMethod.card));
      Analytika.interactions.searched(queryLength: 4, resultCount: 0);
    });

    // Act
    final json = jsonDecode(Analytika.share.toJson()) as Map<String, Object?>;

    // Assert
    expect(json['format'], 'analytika');
    expect(json.containsKey('consent'), isFalse);
    final sessions = json['sessions']! as List<Object?>;
    final session = sessions.single! as Map<String, Object?>;
    expect(session['visits']! as List<Object?>, hasLength(1));
    expect(session['events']! as List<Object?>, hasLength(1));
    final interaction = (session['interactions']! as List<Object?>).single! as Map<String, Object?>;
    expect(interaction['kind'], 'search');
  });

  test('the reads before initialize are setup errors', () {
    // Arrange
    const funnel = Funnel(steps: [FunnelStep.screen(ScreenName('/home'))]);

    // Act
    final reads = <void Function()>[
      () => Analytika.sessions.all.value,
      () => Analytika.reports.indicators.value,
      () => Analytika.reports.funnel(funnel).value,
      Analytika.share.toJson,
    ];

    // Assert
    for (final read in reads) {
      expect(read, throwsAnalytika(AnalytikaErrorCode.notInitialized));
    }
  });

  test('the writes before initialize do nothing', () {
    // Arrange
    const event = CartPaid(items: 1, method: PaymentMethod.card);

    // Act
    void write() {
      trackEvent(event);
      Analytika.interactions.errorShown(const AnalytikaId('offline'));
      Analytika.sessions.setEntrySource(EntrySource.deepLink);
    }

    // Assert
    expect(write, returnsNormally);
  });

  test('dispose leaves the database open for another module', () async {
    // Arrange
    final other = await Database.open(module: _OtherModule(), database: sqlite3.openInMemory());
    addTearDown(other.release);
    await initialize();

    // Act
    await Analytika.dispose();

    // Assert
    expect(Database.isInitialized.value, isTrue);
    expect(Database.leaseCount, 1);
  });

  test('the tables of the module start with its name', () async {
    // Arrange
    final database = sqlite3.openInMemory();
    await startAnalytikaForTest(database: database);

    // Act
    final tables = database
        .select(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name LIKE 'analytika_%' ORDER BY name",
        )
        .map((row) => row['name']);

    // Assert
    expect(tables, [
      'analytika_contexts',
      'analytika_days',
      'analytika_event_firsts',
      'analytika_events',
      'analytika_feature_uses',
      'analytika_features',
      'analytika_heatmap',
      'analytika_interactions',
      'analytika_replay',
      'analytika_run_changes',
      'analytika_runs',
      'analytika_screen_visits',
      'analytika_sessions',
      'analytika_settings',
      'analytika_visit_scrolls',
      'analytika_visit_sections',
    ]);
  });

  group('isInitialized', () {
    test('is false before initialize', () {
      // Arrange
      final isInitialized = Analytika.isInitialized;

      // Act
      final isReady = isInitialized.value;

      // Assert
      expect(isReady, isFalse);
    });

    test('is true once initialize completed', () async {
      // Arrange
      final starting = initialize();

      // Act
      await starting;

      // Assert
      expect(Analytika.isInitialized.value, isTrue);
    });

    test('is false again after dispose', () async {
      // Arrange
      await initialize();

      // Act
      await Analytika.dispose();

      // Assert
      expect(Analytika.isInitialized.value, isFalse);
    });

    test('gives false, true, then false over one start and dispose', () async {
      // Arrange
      final heard = <bool>[];
      final subscription = Analytika.isInitialized.stream.listen(heard.add);
      await pumpEventQueue();

      // Act
      await initialize();
      await pumpEventQueue();
      await Analytika.dispose();
      await pumpEventQueue();

      // Assert
      expect(heard, [false, true, false]);
      await subscription.cancel();
    });

    test('stays false when initialize fails', () async {
      // Arrange
      final heard = <bool>[];
      final subscription = Analytika.isInitialized.stream.listen(heard.add);

      // Act
      await initialize(options: const AnalytikaOptions(retentionDays: 0)).catchError((Object _) {});
      await pumpEventQueue();

      // Assert
      expect(Analytika.isInitialized.value, isFalse);
      expect(heard, [false]);
      await subscription.cancel();
    });
  });
}

final class _OtherModule extends DatabaseModule {
  @override
  ModuleName get name => ModuleName('other');

  @override
  List<DatabaseMigration> get migrations => const [];
}
