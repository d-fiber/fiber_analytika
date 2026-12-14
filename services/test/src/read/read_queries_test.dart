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

import 'package:clock/clock.dart';
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/analytika_matchers.dart';
import '../../support/fake_clock.dart';
import '../../support/read_harness.dart';
import '../../support/restart_session.dart';
import '../../support/sample_events.dart';

const CartPaid _cart = CartPaid(items: 1, method: PaymentMethod.card);

/// Tracks [count] events, alternating carts and products, one second
/// apart on [time].
void _trackMany({required FakeClock time, required int count}) {
  for (var i = 0; i < count; i++) {
    withClock(time.clock, () {
      Analytika.events.track(i.isEven ? _cart : const ProductAdded());
    });
    time.advance(const Duration(seconds: 1));
  }
}

/// Every page of [request], read one after the other.
List<EventPage> _allPages(EventPageRequest request) {
  final pages = <EventPage>[];
  EventPageRequest? next = request;
  while (next != null) {
    final page = Analytika.events.page(next).value;
    pages.add(page);
    next = page.next;
  }
  return pages;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeClock time;

  setUp(() => time = FakeClock(DateTime.utc(2026, 11, 2, 10)));

  tearDown(Analytika.dispose);

  group('the events', () {
    test('are read the newest first, up to a limit', () async {
      // Arrange
      await startRecording();
      _trackMany(time: time, count: 5);

      // Act
      final latest = Analytika.events.latest(2).value;

      // Assert
      expect([for (final event in latest) event.name], [CartPaid.eventName, ProductAdded.eventName]);
      expect(latest.first.id, greaterThan(latest.last.id));
    });

    test('of a session come in the order it tracked them', () async {
      // Arrange
      await startRecording();
      _trackMany(time: time, count: 3);
      final session = Analytika.sessions.currentId!;

      // Act
      final events = Analytika.events.ofSession(session).value;

      // Assert
      expect(events.first.id, lessThan(events.last.id));
      expect(events.every((event) => event.sessionId == session), isTrue);
    });

    test('are filtered by name, time and session', () async {
      // Arrange
      await withClock(time.clock, startRecording);
      _trackMany(time: time, count: 6);
      final start = DateTime.utc(2026, 11, 2, 10, 0, 1);
      final end = DateTime.utc(2026, 11, 2, 10, 0, 4);

      // Act
      final named = Analytika.events.named(CartPaid.eventName).value;
      final between = Analytika.events.between(start: start, end: end).value;
      final none = Analytika.events.where(const EventQuery(names: {})).value;
      final other = Analytika.events.where(const EventQuery(session: SessionId(999))).value;

      // Assert
      expect(named, hasLength(3));
      expect([for (final event in between) event.at.second], [3, 2, 1]);
      expect(none, isEmpty);
      expect(other, isEmpty);
    });

    test('are counted up to the limit, and their existence read', () async {
      // Arrange
      await startRecording();
      _trackMany(time: time, count: 4);

      // Act
      final count = Analytika.events.count.value;
      final limited = Analytika.events.latest(3).count.value;
      final isExisting = Analytika.events.named(CartPaid.eventName).isExisting.value;
      final isFoundWithEmptyLimit = Analytika.events.latest(0).isExisting.value;
      final isMissingFound = Analytika.events.named(const AnalytikaEventName('missing')).isExisting.value;

      // Assert
      expect(count, 4);
      expect(limited, 3);
      expect(isExisting, isTrue);
      expect(isFoundWithEmptyLimit, isFalse);
      expect(isMissingFound, isFalse);
    });

    test('refuse a query they cannot run', () async {
      // Arrange
      await startRecording();
      final start = DateTime.utc(2026);

      // Act
      final reads = <void Function()>[
        () => Analytika.events.latest(-1).value,
        () => Analytika.events.latest(-1).count.value,
        () => Analytika.events.between(start: start, end: start.subtract(const Duration(days: 1))).value,
        () => Analytika.events.page(const EventPageRequest(size: 0)).value,
        () => Analytika.sessions.latest(-1).value,
      ];

      // Assert
      for (final read in reads) {
        expect(read, throwsAnalytika(AnalytikaErrorCode.invalidQuery));
      }
    });
  });

  group('the pages of events', () {
    test('cover every event once, the last one with no next', () async {
      // Arrange
      await startRecording();
      _trackMany(time: time, count: 7);

      // Act
      final pages = _allPages(const EventPageRequest(size: 3));

      // Assert
      expect([for (final page in pages) page.events.length], [3, 3, 1]);
      final ids = [
        for (final page in pages)
          for (final event in page.events) event.id,
      ];
      expect(ids.toSet(), hasLength(7));
      expect(pages.last.next, isNull);
    });

    test('a full last page has no next', () async {
      // Arrange
      await startRecording();
      _trackMany(time: time, count: 4);

      // Act
      final pages = _allPages(const EventPageRequest(size: 2));

      // Assert
      expect([for (final page in pages) page.events.length], [2, 2]);
    });

    test('stay stable, the newest first, while events are tracked', () async {
      // Arrange
      await startRecording();
      _trackMany(time: time, count: 6);
      final first = Analytika.events.page(const EventPageRequest(size: 2)).value;

      // Act
      _trackMany(time: time, count: 3);
      final rest = _allPages(first.next!);

      // Assert
      final seen = [
        for (final event in first.events) event.id,
        for (final page in rest)
          for (final event in page.events) event.id,
      ];
      expect(seen, hasLength(6));
      expect(seen.toSet(), hasLength(6));
    });

    test('give the events tracked meanwhile at the end, the oldest first', () async {
      // Arrange
      await startRecording();
      _trackMany(time: time, count: 4);
      const request = EventPageRequest(query: EventQuery(order: EventOrder.oldestFirst), size: 3);
      final first = Analytika.events.page(request).value;

      // Act
      _trackMany(time: time, count: 2);
      final rest = _allPages(first.next!);

      // Assert
      final seen = [
        for (final event in first.events) event.id,
        for (final page in rest)
          for (final event in page.events) event.id,
      ];
      expect(seen, hasLength(6));
      expect(seen, orderedEquals([...seen]..sort()));
    });

    test('a stream of the first page gives the new events', () async {
      // Arrange
      await startRecording();
      _trackMany(time: time, count: 2);
      final heard = Heard(Analytika.events.page(const EventPageRequest(size: 2)).stream);
      await settle();

      // Act
      _trackMany(time: time, count: 1);
      await settle();

      // Assert
      expect(heard.values, hasLength(2));
      expect(heard.values.last.events.first.id, greaterThan(heard.values.first.events.first.id));
      await heard.cancel();
    });
  });

  group('the sessions', () {
    test('are read by id, by time, the latest first, and counted', () async {
      // Arrange
      await startRecording();
      restartSession();
      restartSession();
      final current = Analytika.sessions.currentId!;

      // Act
      final all = Analytika.sessions.all.value;
      final latest = Analytika.sessions.latest(2).value;
      final byId = Analytika.sessions.byId(current).value;
      final missing = Analytika.sessions.byId(const SessionId(999)).value;
      final count = Analytika.sessions.count.value;
      final none = Analytika.sessions.between(start: DateTime.utc(2000), end: DateTime.utc(2001)).value;

      // Assert
      expect([for (final session in all) session.number], [3, 2, 1]);
      expect([for (final session in latest) session.number], [3, 2]);
      expect(byId!.id, current);
      expect(Analytika.sessions.current.value!.id, current);
      expect(missing, isNull);
      expect(count, 3);
      expect(none, isEmpty);
    });

    test('clear deletes every session but the current one', () async {
      // Arrange
      await startRecording();
      restartSession();
      Analytika.events.track(_cart);
      final current = Analytika.sessions.currentId!;

      // Act
      final deleted = Analytika.sessions.clear();

      // Assert
      expect(deleted, 1);
      expect([for (final s in Analytika.sessions.all.value) s.id], [current]);
      expect(Analytika.events.count.value, 1);
      expect(Analytika.reports.indicators.value.sessionCount, 2);
    });

    test('clearBefore keeps the sessions from the cutoff', () async {
      // Arrange
      await withClock(time.clock, startRecording);
      withClock(time.clock, endSession);
      time.advance(const Duration(hours: 1));
      withClock(time.clock, startSession);
      final cutoff = time.clock.now();

      // Act
      final deleted = withClock(time.clock, () => Analytika.sessions.clearBefore(cutoff));

      // Assert
      expect(deleted, 1);
      expect(Analytika.sessions.count.value, 1);
    });

    test('clear before initialize is refused', () {
      // Arrange
      final sessions = Analytika.sessions;

      // Act
      void clear() => sessions.clear();

      // Assert
      expect(clear, throwsAnalytika(AnalytikaErrorCode.notInitialized));
    });
  });

  group('the share', () {
    test('takes the sessions of a query', () async {
      // Arrange
      await startRecording();
      restartSession();

      // Act
      final one = Analytika.share.toJson(const SessionQuery(limit: 1));
      final all = Analytika.share.toJson();

      // Assert
      expect(RegExp('"number"').allMatches(one), hasLength(1));
      expect(RegExp('"number"').allMatches(all), hasLength(2));
    });
  });
}
