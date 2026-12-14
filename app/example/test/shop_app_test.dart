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
import 'package:fiber_app_analytika/fiber_app_analytika.dart';
import 'package:fiber_app_analytika_example/fiber_app_analytika_example.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/services_stand_in.dart';

void testShop({
  required String description,
  required Future<void> Function(WidgetTester tester, ServicesStandIn services) body,
}) {
  testWidgets(description, (tester) async {
    final services = await ServicesStandIn.start();
    AnalytikaApp.start();
    try {
      await tester.pumpWidget(ShopApp());
      await tester.pumpAndSettle();
      await body(tester, services);
    } finally {
      AnalytikaApp.stop();
      services.stop();
    }
  });
}

Future<void> _openCart(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Add Apples'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Cart (1)'));
  await tester.pumpAndSettle();
}

void main() {
  testShop(
    description: 'each screen is recorded by its route',
    body: (tester, services) async {
      await _openCart(tester);

      expect(services.screens(), ['/', '/cart']);
    },
  );

  testShop(
    description: 'the cart keeps the count of its products, not their names',
    body: (tester, services) async {
      await _openCart(tester);

      expect(services.visits().last.arguments?.values, {'items': 1});
    },
  );

  testShop(
    description: 'a tap on a tracked button is named by its id',
    body: (tester, services) async {
      await tester.tap(find.byTooltip('Add Bread'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add Cheese'));
      await tester.pumpAndSettle();

      expect(services.labelsOf(InteractionKind.tap), [ShopIds.addToCart.name, ShopIds.addToCart.name]);
    },
  );

  testShop(
    description: 'the checkout form records its start and its payment',
    body: (tester, services) async {
      await _openCart(tester);

      await tester.enterText(find.widgetWithText(TextField, 'Email'), 'ana@example.com');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pay'));
      await tester.pumpAndSettle();

      expect(services.labelsOf(InteractionKind.formStarted), [ShopIds.checkout.name]);
      expect(services.labelsOf(InteractionKind.formSubmitted), [ShopIds.checkout.name]);
      expect(find.text('Paid, thank you'), findsOneWidget);
    },
  );

  testShop(
    description: 'what the user typed is never recorded',
    body: (tester, services) async {
      await _openCart(tester);

      await tester.enterText(find.widgetWithText(TextField, 'Email'), 'ana@example.com');
      await tester.pumpAndSettle();

      final recorded = [for (final line in services.interactions()) '${line.target} ${line.detail}'].join();
      expect(recorded, isNot(contains('ana@example.com')));
    },
  );
}
