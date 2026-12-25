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
import 'package:fiber_services_analytika_example/fiber_services_analytika_example.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/sqlite3.dart';

import 'support/app_screens.dart';

void testShop({
  required String description,
  required Future<void> Function(WidgetTester tester, List<String> sent) body,
}) {
  testWidgets(description, (tester) async {
    final sent = <String>[];
    await startAnalytikaForTest(
      database: sqlite3.openInMemory(),
      sender: BackendSender((body) async => sent.add(body)).send,
    );
    try {
      await body(tester, sent);
    } finally {
      await Analytika.dispose();
    }
  });
}

void main() {
  const analytics = ShopAnalytics();

  testShop(
    description: 'each paid cart is counted from the start',
    body: (tester, sent) async {
      analytics
        ..cartPaid(items: 2)
        ..cartPaid(items: 5);

      expect(analytics.paidCarts.value, 2);
      expect(Analytika.reports.indicators.value.eventCounts[ShopAnalytics.paid.name], 2);
      expect(ShopAnalytics.paid.sent, [const CartPaidSent(items: 2), const CartPaidSent(items: 5)]);
    },
  );

  testShop(
    description: 'the funnel follows the screens of the app to the payment',
    body: (tester, sent) async {
      final session = Analytika.sessions.currentId;
      if (session == null) fail('A session starts with the analytics.');
      await visitScreens(session: session, screens: const [ScreenName('/catalog'), ScreenName('/cart')]);

      analytics.cartPaid(items: 1);

      final report = analytics.checkoutFunnel();
      expect(report.steps.map((step) => step.reached), [1, 1, 1]);
    },
  );

  testShop(
    description: 'a search keeps the length of the query, never the query',
    body: (tester, sent) async {
      analytics.searched(query: 'blue cheese', results: 3);

      expect(Analytika.share.toJson(), allOf(contains('11'), isNot(contains('blue cheese'))));
    },
  );

  testShop(
    description: 'sending hands the export to the back end',
    body: (tester, sent) async {
      analytics.cartPaid(items: 3);

      final result = await analytics.send();

      expect(result, AnalytikaSendResult.sent);
      final export = jsonDecode(sent.single) as Map<String, Object?>;
      expect(export['sessions'], hasLength(1));
      expect(sent.single, contains('cart_paid'));
    },
  );

  testShop(
    description: 'the page pays a cart and shows the count',
    body: (tester, sent) async {
      await tester.pumpWidget(const MaterialApp(home: AnalyticsPage(analytics: analytics)));
      await tester.tap(find.text('Pay a cart'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();

      expect(find.text('1 carts paid'), findsOneWidget);
      expect(find.text('Last send: sent'), findsOneWidget);
      expect(sent, hasLength(1));
    },
  );
}
