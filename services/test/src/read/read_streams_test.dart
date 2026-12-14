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
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/analytika_matchers.dart';
import '../../support/read_harness.dart';
import '../../support/restart_session.dart';
import '../../support/sample_events.dart';

const CartPaid _cart = CartPaid(items: 1, method: PaymentMethod.card);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Analytika.dispose);

  group('a read of the database', () {
    test('gives its result when it is listened to', () async {
      // Arrange
      await startRecording();
      Analytika.events.track(_cart);

      // Act
      final heard = Heard(Analytika.events.count.stream);
      await settle();

      // Assert
      expect(heard.values, [1]);
      await heard.cancel();
    });

    test('gives its result again after a write that changes it', () async {
      // Arrange
      await startRecording();
      final heard = Heard(Analytika.events.count.stream);
      await settle();

      // Act
      Analytika.events.track(_cart);
      await settle();
      Analytika.events.track(_cart);
      await settle();

      // Assert
      expect(heard.values, [0, 1, 2]);
      await heard.cancel();
    });

    test('gives nothing after a write that leaves it unchanged', () async {
      // Arrange
      await startRecording();
      final heard = Heard(Analytika.events.named(CartPaid.eventName).count.stream);
      await settle();

      // Act
      Analytika.events.track(const ProductAdded());
      Analytika.interactions.retried(const AnalytikaId('reload'));
      await settle();

      // Assert
      expect(heard.values, [0]);
      await heard.cancel();
    });

    test('gives a burst of writes once', () async {
      // Arrange
      await startRecording();
      final heard = Heard(Analytika.events.count.stream);
      await settle();

      // Act
      for (var i = 0; i < 100; i++) {
        Analytika.events.track(_cart);
      }
      await settle();

      // Assert
      expect(heard.values, [0, 100]);
      await heard.cancel();
    });

    test('reads again on listen what was written after it was asked for', () async {
      // Arrange
      await startRecording();
      final stream = Analytika.events.count.stream;
      Analytika.events.track(_cart);

      // Act
      final heard = Heard(stream);
      await settle();

      // Assert
      expect(heard.values, [1]);
      await heard.cancel();
    });

    test('a cancelled subscription leaves nothing behind', () async {
      // Arrange
      await startRecording();
      final heard = Heard(Analytika.sessions.all.stream);
      await settle();

      // Act
      await heard.cancel();
      Analytika.events.track(_cart);
      await settle();

      // Assert
      expect(heard.values, hasLength(1));
    });

    test('dispose closes the stream', () async {
      // Arrange
      await startRecording();
      final heard = Heard(Analytika.reports.indicators.stream);
      await settle();

      // Act
      await Analytika.dispose();
      await settle();

      // Assert
      expect(heard.isDone, isTrue);
    });

    test('a read that fails is an exception in the stream, which goes on', () async {
      // Arrange
      await startRecording();
      final heard = Heard(Analytika.reports.indicators.stream);
      await settle();
      readDatabase.execute('DROP TABLE analytika_events');

      // Act
      Analytika.interactions.retried(const AnalytikaId('reload'));
      await settle();

      // Assert
      expect(heard.errors.single, isAnalytikaException(AnalytikaErrorCode.unavailable));
      expect(heard.isDone, isFalse);
      await heard.cancel();
    });

    test('throws before initialize when read now', () {
      // Arrange
      final reads = <void Function()>[
        () => Analytika.reports.indicators.value,
        () => Analytika.screens.performance.value,
      ];

      // Act
      final calls = reads;

      // Assert
      for (final call in calls) {
        expect(call, throwsAnalytika(AnalytikaErrorCode.notInitialized));
      }
    });

    test('gives the error then ends when listened to before initialize', () async {
      // Arrange
      final stream = Analytika.sessions.all.stream;

      // Act
      final heard = Heard(stream);
      await settle();

      // Assert
      expect(heard.values, isEmpty);
      expect(heard.errors.single, isAnalytikaException(AnalytikaErrorCode.notInitialized));
      expect(heard.isDone, isTrue);
    });

    test('a stream taken before dispose and listened to after gives the error '
        'then ends', () async {
      // Arrange
      await startRecording();
      final stream = Analytika.sessions.count.stream;
      await Analytika.dispose();

      // Act
      final heard = Heard(stream);
      await settle();

      // Assert
      expect(heard.values, isEmpty);
      expect(heard.errors.single, isAnalytikaException(AnalytikaErrorCode.notInitialized));
      expect(heard.isDone, isTrue);
    });
    test('gives each listener its own results', () async {
      // Arrange
      await startRecording();
      final stream = Analytika.events.count.stream;
      final first = Heard(stream);
      await settle();
      Analytika.events.track(_cart);
      await settle();

      // Act
      final second = Heard(stream);
      await settle();
      Analytika.events.track(_cart);
      await settle();

      // Assert
      expect(first.values, [0, 1, 2]);
      expect(second.values, [1, 2]);
      await first.cancel();
      await second.cancel();
    });

    test('reads again only after a write to its tables, once per burst', () async {
      // Arrange
      await startRecording();
      var reads = 0;
      final read = AnalytikaObservable<int>.stored(
        read: () => ++reads,
        same: (previous, next) => previous == next,
        tables: const [AnalytikaTable.events],
      );
      final heard = Heard(read.stream);
      await settle();

      // Act
      for (var i = 0; i < 10; i++) {
        Analytika.interactions.retried(const AnalytikaId('reload'));
      }
      await settle();
      final afterOtherWrites = reads;
      for (var i = 0; i < 10; i++) {
        Analytika.events.track(_cart);
      }
      await settle();

      // Assert
      expect(afterOtherWrites, 1);
      expect(reads, 2);
      expect(heard.values, [1, 2]);
      await heard.cancel();
    });
  });

  group('the sessions', () {
    test('give the current one, which a new session replaces', () async {
      // Arrange
      await startRecording();
      final heard = Heard(Analytika.sessions.current.stream);
      await settle();

      // Act
      endSession();
      await settle();
      startSession();
      await settle();

      // Assert
      expect([for (final session in heard.values) session?.number], [1, null, 2]);
      await heard.cancel();
    });
  });
}
