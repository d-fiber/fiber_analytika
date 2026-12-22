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

import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:fiber_services_analytika/testing.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/read_harness.dart';
import '../support/sample_events.dart';
import '../support/sample_tracks.dart';
import '../support/scenario_harness.dart';

const AnalytikaEventName _cartPaid = AnalytikaEventName('cart_paid');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testScenario(
    description: 'a track writes one field per parameter, as any event of the same name and fields',
    body: (tester) async {
      // Arrange
      trackEvent(const CartPaid(items: 2, method: PaymentMethod.card));

      // Act
      analytika.cart.paid(items: 2, method: PaymentMethod.card);

      // Assert
      final events = Analytika.events.named(_cartPaid).value;
      expect(events, hasLength(2));
      expect(events.first.fields, events.last.fields);
      expect(events.first.fields, {'items': 2, 'method': 'card'});
    },
  );

  testScenario(
    description: 'the reports and the export of the facade read the tracked events',
    body: (tester) async {
      // Arrange
      analytika.cart.checkoutStarted();

      // Act
      analytika.cart.paid(items: 1, method: PaymentMethod.cash);

      // Assert
      final funnel = Analytika.reports
          .funnel(
            const Funnel(
              steps: [FunnelStep.event(AnalytikaEventName('cart_checkout_started')), FunnelStep.event(_cartPaid)],
            ),
          )
          .value;
      expect(funnel.steps.map((step) => step.reached), [1, 1]);
      expect(Analytika.reports.indicators.value.eventCounts[_cartPaid], 1);
      final export = jsonDecode(Analytika.share.toJson()) as Map<String, Object?>;
      expect(jsonEncode(export), contains('"name":"cart_paid"'));
    },
  );

  testScenario(
    description: 'the reads of a track count every event of its name',
    body: (tester) async {
      // Arrange
      trackEvent(const CartPaid(items: 2, method: PaymentMethod.card));

      // Act
      analytika.cart.paid(items: 3, method: PaymentMethod.card);

      // Assert
      expect(analytika.cart.paid.count.value, 2);
      expect(analytika.cart.paid.countSince(const Duration(days: 1)).value, 2);
      expect(analytika.cart.paid.lastAt.value, isNotNull);
      expect(analytika.cart.paid.timeToFirst.value, isNotNull);
      expect(analytika.cart.checkoutStarted.count.value, 0);
      expect(analytika.cart.checkoutStarted.lastAt.value, isNull);
    },
  );

  testScenario(
    description: 'a count since a window leaves out the events sent before it',
    body: (tester) async {
      // Arrange
      analytika.cart.paid(items: 3, method: PaymentMethod.card);

      // Act
      await tester.pump(const Duration(minutes: 2));

      // Assert
      expect(analytika.cart.paid.countSince(const Duration(minutes: 1)).value, 0);
      expect(analytika.cart.paid.countSince(const Duration(minutes: 3)).value, 1);
    },
  );

  test('the count of a track moves in its stream when the event is sent', () async {
    // Arrange
    await startRecording();
    addTearDown(Analytika.dispose);
    final heard = Heard(analytika.cart.paid.count.stream);
    await settle();

    // Act
    analytika.cart.paid(items: 3, method: PaymentMethod.card);
    await settle();

    // Assert
    expect(heard.values, [0, 1]);
    await heard.cancel();
  });

  testScenario(
    description: 'a funnel of tracks gives the conversion of its last step as its rate',
    body: (tester) async {
      // Arrange
      final checkout = analytika.funnel(steps: [analytika.cart.checkoutStarted, analytika.cart.paid]);
      analytika.cart.checkoutStarted();
      analytika.cart.checkoutStarted();

      // Act
      analytika.cart.paid(items: 1, method: PaymentMethod.card);

      // Assert
      expect(checkout.value.steps.map((step) => step.reached), [1, 1]);
      expect(checkout.rate.value, 1);
      expect(analytika.funnel(steps: const []).rate.value, 0);
    },
  );

  testScenario(
    description: 'a funnel without a first step reached has a rate of 0',
    body: (tester) async {
      // Arrange
      final checkout = analytika.funnel(steps: [analytika.cart.checkoutStarted, analytika.cart.paid]);

      // Act
      analytika.cart.paid(items: 1, method: PaymentMethod.card);

      // Assert
      expect(checkout.rate.value, 0);
    },
  );

  testScenario(
    description: 'the session reads give the session now and how many started',
    body: (tester) async {
      // Arrange
      final session = analytika.session;

      // Act
      final current = session.current.value;

      // Assert
      expect(current?.id, Analytika.sessions.currentId);
      expect(session.count.value, 1);
    },
  );

  testScenario(
    description: 'sent gives the values of each call, oldest first, and nothing of another event',
    body: (tester) async {
      // Arrange
      analytika.cart.paid(items: 1, method: PaymentMethod.card);

      // Act
      analytika.cart.paid(items: 2, method: PaymentMethod.cash);

      // Assert
      expect(analytika.cart.paid.sent, [
        const CartPaidSent(items: 1, method: PaymentMethod.card),
        const CartPaidSent(items: 2, method: PaymentMethod.cash),
      ]);
      expect(analytika.cart.checkoutStarted.sent, isEmpty);
    },
  );

  testWidgets('sent works without the analytics, which then keep the event for their start', (tester) async {
    // Arrange
    captureTracksForTest();
    addTearDown(stopCapturingTracksForTest);

    // Act
    analytika.cart.paid(items: 4, method: PaymentMethod.card);

    // Assert
    expect(analytika.cart.paid.sent, [const CartPaidSent(items: 4, method: PaymentMethod.card)]);
    expect(() => analytika.cart.paid.count.value, throwsA(isA<AnalytikaException>()));
  });

  testWidgets('sent tells how to start the capture when nothing keeps the values', (tester) async {
    // Arrange
    stopCapturingTracksForTest();

    // Act
    List<CartPaidSent> read() => analytika.cart.paid.sent;

    // Assert
    expect(
      read,
      throwsA(isA<StateError>().having((error) => error.message, 'message', contains('captureTracksForTest'))),
    );
  });

  testWidgets('a new capture forgets what the one before kept', (tester) async {
    // Arrange
    captureTracksForTest();
    addTearDown(stopCapturingTracksForTest);
    analytika.cart.paid(items: 4, method: PaymentMethod.card);

    // Act
    captureTracksForTest();

    // Assert
    expect(analytika.cart.paid.sent, isEmpty);
  });
}
