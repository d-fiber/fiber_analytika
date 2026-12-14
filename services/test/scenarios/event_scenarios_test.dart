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

import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:fiber_services_analytika/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../support/analytika_matchers.dart';
import '../support/sample_events.dart';
import '../support/scenario_harness.dart';

/// An event whose fields the test chooses.
final class _FreeEvent extends AnalytikaEvent {
  @override
  final AnalytikaEventName name;
  final Map<String, Object?> fields;

  const _FreeEvent({required this.name, required this.fields});

  @override
  Map<String, Object?> toJson() => fields;
}

/// An event whose fields cannot be read.
final class _BrokenEvent extends AnalytikaEvent {
  const _BrokenEvent();

  @override
  AnalytikaEventName get name => const AnalytikaEventName('broken');

  @override
  Map<String, Object?> toJson() => throw StateError('No fields.');
}

/// An event numbered [index], to check the order.
final class _Numbered extends AnalytikaEvent {
  final int index;

  const _Numbered(this.index);

  @override
  AnalytikaEventName get name => const AnalytikaEventName('numbered');

  @override
  Map<String, Object?> toJson() => {'index': index};
}

/// A value the app forgot to make JSON.
final class _Opaque {
  const _Opaque();

  @override
  String toString() => 'opaque';
}

List<RecordedEvent> _events() => Analytika.events.ofSession(Analytika.sessions.currentId!).value;

/// Opens a database file, launches the analytics on it, and returns its
/// path, so that a later `Analytika.initialize()` replays what was kept.
Future<String> _launchedOnDisk(Directory folder) async {
  final path = p.join(folder.path, 'app.sqlite');
  await startAnalytikaForTest(database: sqlite3.open(path));
  await Analytika.dispose();
  return path;
}

Future<void> _launch(String path) => startAnalytikaForTest(database: sqlite3.open(path));

void main() {
  testScenario(
    description: 'an event with an empty name is refused with a typed error',
    body: (tester) async {
      // Arrange
      const event = _FreeEvent(name: AnalytikaEventName(''), fields: {});

      // Act
      void track() => Analytika.events.track(event);

      // Assert
      expect(track, throwsAnalytika(AnalytikaErrorCode.emptyEventName));
      expect(rawRows('analytika_events'), isEmpty);
    },
  );

  testScenario(
    description: 'a payload of one megabyte is kept whole',
    body: (tester) async {
      // Arrange
      final text = 'x' * (1024 * 1024);

      // Act
      Analytika.events.track(_FreeEvent(name: const AnalytikaEventName('big'), fields: {'t': text}));

      // Assert
      expect(_events().single.fields['t'], text);
    },
  );

  testScenario(
    description: 'unicode names and fields come back as they were',
    body: (tester) async {
      // Arrange
      const name = AnalytikaEventName('panier_payé_🛒_付款');
      const fields = {'note': 'naïve "quoted" \\ \n עברית 😀', 'zero': '\u0000'};

      // Act
      Analytika.events.track(const _FreeEvent(name: name, fields: fields));

      // Assert
      final event = _events().single;
      expect(event.name, name);
      expect(event.fields, fields);
      expect(
        ((jsonDecode(Analytika.share.toJson()) as Map<String, Object?>)['sessions']! as List<Object?>).toString(),
        contains('😀'),
      );
    },
  );

  testScenario(
    description:
        'values that are not JSON are written by name, time, '
        'microseconds or text',
    body: (tester) async {
      // Arrange
      final fields = <String, Object?>{
        'method': PaymentMethod.cash,
        'at': DateTime.utc(2026, 1, 2, 3, 4, 5),
        'took': const Duration(milliseconds: 1500),
        'tags': {'a', 'b'},
        'nested': [PaymentMethod.card, const _Opaque()],
        'object': const _Opaque(),
        'nan': double.nan,
        'infinite': double.infinity,
        'byNumber': {1: 'one'},
        'nothing': null,
      };

      // Act
      Analytika.events.track(_FreeEvent(name: const AnalytikaEventName('mixed'), fields: fields));

      // Assert
      expect(_events().single.fields, {
        'method': 'cash',
        'at': '2026-01-02T03:04:05.000Z',
        'took': 1500000,
        'tags': ['a', 'b'],
        'nested': ['card', 'opaque'],
        'object': 'opaque',
        'nan': 'NaN',
        'infinite': 'Infinity',
        'byNumber': '{1: one}',
        'nothing': null,
      });
    },
  );

  testScenario(
    description:
        'an event whose fields throw is dropped and the next one is '
        'kept',
    body: (tester) async {
      // Arrange
      Analytika.events.track(const _BrokenEvent());

      // Act
      Analytika.events.track(const ProductAdded());

      // Assert
      expect(_events().single.name, ProductAdded.eventName);
    },
  );

  testScenario(
    description: 'an event whose fields hold themselves is dropped',
    body: (tester) async {
      // Arrange
      final loop = <Object?>[];
      loop.add(loop);

      // Act
      Analytika.events.track(_FreeEvent(name: const AnalytikaEventName('loop'), fields: {'l': loop}));

      // Assert
      expect(_events(), isEmpty);
    },
  );

  testScenario(
    description:
        'a thousand events tracked from microtasks are each kept '
        'once, in order',
    body: (tester) async {
      // Arrange
      final tracks = [
        for (var i = 0; i < 1000; i++) Future<void>.microtask(() => Analytika.events.track(_Numbered(i))),
      ];

      // Act
      await Future.wait(tracks);

      // Assert
      final events = _events();
      expect(events.map((event) => event.fields['index']), [for (var i = 0; i < 1000; i++) i]);
      expect(events.map((event) => event.id).toSet(), hasLength(1000));
    },
  );

  testScenario(
    description: 'events tracked in the same microsecond keep their order',
    body: (tester) async {
      // Arrange
      const events = [_Numbered(0), _Numbered(1), _Numbered(2)];

      // Act
      events.forEach(Analytika.events.track);

      // Assert
      expect(_events().map((event) => event.fields['index']), [0, 1, 2]);
      expect(_events().map((event) => event.at).toSet(), hasLength(1));
    },
  );

  testScenario(
    description: 'an event with no screen on top has no screen',
    body: (tester) async {
      // Arrange
      const event = ProductAdded();

      // Act
      Analytika.events.track(event);

      // Assert
      expect(_events().single.screen, isNull);
    },
  );

  testWidgets('past the limit before initialize, the oldest events are '
      'dropped and the others kept in order at their time', (tester) async {
    // Arrange
    final folder = Directory.systemTemp.createTempSync('analytika');
    addTearDown(() => folder.deleteSync(recursive: true));
    final path = await _launchedOnDisk(folder);
    for (var i = 0; i < Analytika.pendingLimit + 100; i++) {
      Analytika.events.track(_Numbered(i));
      await tester.pump(const Duration(milliseconds: 1));
    }

    // Act
    await _launch(path);

    // Assert
    final events = _events();
    expect(events, hasLength(Analytika.pendingLimit));
    expect(events.first.fields['index'], 100);
    expect(events.last.fields['index'], Analytika.pendingLimit + 99);
    final times = events.map((event) => event.at).toList();
    expect(times, orderedEquals([...times]..sort()));
    expect(times.first.isBefore(times.last), isTrue);
    await Analytika.dispose();
  });

  testWidgets('an event tracked after dispose is written by the next '
      'initialize', (tester) async {
    // Arrange
    final folder = Directory.systemTemp.createTempSync('analytika');
    addTearDown(() => folder.deleteSync(recursive: true));
    final path = await _launchedOnDisk(folder);
    Analytika.events.track(const ProductAdded());

    // Act
    await _launch(path);

    // Assert
    expect(_events().single.name, ProductAdded.eventName);
    await Analytika.dispose();
  });

  testWidgets('an event with an empty name is refused before initialize too', (tester) async {
    // Arrange
    const event = _FreeEvent(name: AnalytikaEventName(''), fields: {});

    // Act
    void track() => Analytika.events.track(event);

    // Assert
    expect(track, throwsAnalytika(AnalytikaErrorCode.emptyEventName));
  });
}
