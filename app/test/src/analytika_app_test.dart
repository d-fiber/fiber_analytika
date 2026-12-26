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

import 'package:fiber_analytika/recording.dart';
import 'package:fiber_app_analytika/fiber_app_analytika.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/read_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(AnalytikaApp.stop);

  test('start records and stop stops, each once', () async {
    // Arrange
    final heard = Heard(AnalytikaApp.isRunning.stream);
    await settle();

    // Act
    AnalytikaApp.start();
    await settle();
    AnalytikaApp.start();
    await settle();
    AnalytikaApp.stop();
    await settle();
    AnalytikaApp.stop();
    await settle();

    // Assert
    expect(heard.values, [false, true, false]);
    expect(AnalytikaApp.isRunning.value, isFalse);
    await heard.cancel();
  });

  test('gives each listener its own results', () async {
    // Arrange
    final first = Heard(AnalytikaApp.isRunning.stream);
    final second = Heard(AnalytikaApp.isRunning.stream);
    await settle();

    // Act
    AnalytikaApp.start();
    await settle();
    AnalytikaApp.stop();
    await settle();

    // Assert
    expect(first.values, [false, true, false]);
    expect(second.values, [false, true, false]);
    await first.cancel();
    await second.cancel();
  });

  testWidgets('without Analytika.initialize() the app records nothing and '
      'never fails', (tester) async {
    // Arrange
    AnalytikaApp.start();
    await tester.pumpWidget(
      AnalytikaRoot(
        child: MaterialApp(
          navigatorObservers: [AnalytikaNavigatorObserver()],
          routes: {
            '/': (context) =>
                ElevatedButton(onPressed: () => Navigator.of(context).pushNamed('/cart'), child: const Text('Cart')),
            '/cart': (_) =>
                ListView(children: [for (var i = 0; i < 30; i++) SizedBox(height: 80, child: Text('Item $i'))]),
          },
        ),
      ),
    );

    // Act
    await tester.tap(find.text('Cart'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      await tester.tapAt(const Offset(10, 10));
    }
    await tester.pump(const Duration(seconds: 2));

    // Assert
    expect(tester.takeException(), isNull);
    expect(AnalytikaApp.isRunning.value, isTrue);
    expect(AnalytikaLink.isInitialized.value, isFalse);
    expect(AnalytikaLink.session, isNull);
    expect(AnalytikaLink.visitId, isNull);
  });
}
