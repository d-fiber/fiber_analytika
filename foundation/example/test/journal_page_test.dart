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
import 'package:fiber_analytika_example/fiber_analytika_example.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AnalytikaDaos daos;

  setUp(() => (daos = AnalytikaDaos()).initialize(isInMemory: true));

  tearDown(() => daos.dispose());

  Widget page() => MaterialApp(
    home: JournalPage(
      journal: AnalytikaJournal(daos),
      recorder: CheckoutRecorder(daos: daos),
    ),
  );

  testWidgets('the journal starts empty', (tester) async {
    await tester.pumpWidget(page());

    expect(find.text('0 carts paid, 0 taps on the cart'), findsOneWidget);
    expect(find.textContaining('Session'), findsNothing);
  });

  testWidgets('each checkout recorded shows as a session', (tester) async {
    await tester.pumpWidget(page());

    await tester.tap(find.byTooltip('Record a checkout'));
    await tester.pump();
    await tester.tap(find.byTooltip('Record a checkout'));
    await tester.pump();

    expect(find.text('2 carts paid, 2 taps on the cart'), findsOneWidget);
    expect(find.text('Session 2'), findsOneWidget);
    expect(find.text('/catalog > /cart'), findsNWidgets(2));
  });
}
