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
import 'package:fiber_app_analytika/src/capture/tap/rage_tap_options.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/analytika_harness.dart';
import '../../support/recorded.dart';

const RageTapOptions _rageTaps = RageTapOptions();

/// [home] in an app with no widget of the analytics around it, only an
/// observer on its navigator.
Widget _plainApp({required Widget home, Map<String, WidgetBuilder> routes = const {}}) =>
    MaterialApp(home: home, routes: routes, navigatorObservers: [AnalytikaNavigatorObserver()]);

List<TapInteraction> _taps() => currentInteractions().whereType<TapInteraction>().toList();

void main() {
  testAnalytika(
    description: 'a tap is captured without any widget around the app',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        _plainApp(
          home: Scaffold(
            body: Center(
              child: Tracked(
                id: const AnalytikaId('pay'),
                child: FilledButton(onPressed: () {}, child: const Text('Pay')),
              ),
            ),
          ),
        ),
      );

      // Act
      await tester.tap(find.text('Pay'));

      // Assert
      final tap = _taps().single;
      expect(tap.kind, TapKind.tap);
      expect(tap.target, const AnalytikaTarget(label: 'pay', source: TargetSource.id));
      expect(tap.x, 0.5);
      expect(tap.y, 0.5);
    },
    rageTaps: _rageTaps,
  );

  testAnalytika(
    description:
        'a tap on nothing interactive is a dead tap without any '
        'widget around the app',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        _plainApp(
          home: const Scaffold(body: Center(child: Text('Banner'))),
        ),
      );

      // Act
      await tester.tap(find.text('Banner'));

      // Assert
      expect(_taps().single.kind, TapKind.deadTap);
    },
    rageTaps: _rageTaps,
  );

  testAnalytika(
    description:
        'the tap that opens a screen is recorded on the screen it '
        'was made on',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        _plainApp(
          home: Builder(
            builder: (context) => TextButton(
              key: const ValueKey('open_cart'),
              onPressed: () => Navigator.of(context).pushNamed('/cart'),
              child: const Text('Cart'),
            ),
          ),
          routes: {'/cart': (_) => const Scaffold(body: Text('Your cart'))},
        ),
      );

      // Act
      await tester.tap(find.text('Cart'));
      await tester.pumpAndSettle();

      // Assert
      final tap = _taps().single;
      expect(tap.screen, const ScreenName('/'));
      expect(currentVisits().last.screen, const ScreenName('/cart'));
    },
    rageTaps: _rageTaps,
  );

  testAnalytika(
    description:
        'the time in a text field is kept without any widget around '
        'the app',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        _plainApp(
          home: const Scaffold(
            body: Tracked(id: AnalytikaId('email'), child: TextField()),
          ),
        ),
      );
      await tester.tap(find.byType(TextField));
      await tester.pump(const Duration(seconds: 2));

      // Act
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();

      // Assert
      final focus = currentInteractions().whereType<FieldFocusInteraction>().single;
      expect(focus.field.label, 'email');
      expect(focus.duration, greaterThanOrEqualTo(const Duration(seconds: 2)));
    },
    rageTaps: _rageTaps,
  );

  testAnalytika(
    description:
        'the deepest scroll is kept without any widget around the '
        'app',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        _plainApp(
          home: Scaffold(
            body: ListView(children: [for (var i = 0; i < 40; i++) SizedBox(height: 50, child: Text('$i'))]),
          ),
        ),
      );

      // Act
      await tester.drag(find.byType(ListView), const Offset(0, -700));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await tester.pumpAndSettle();

      // Assert
      final scroll = currentVisits().single.maxScrollPercent;
      expect(scroll, greaterThan(40));
      expect(scroll, lessThan(100));
    },
    rageTaps: _rageTaps,
  );

  testAnalytika(
    description: 'nothing is captured once the capture stops',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        _plainApp(
          home: Center(
            child: TextButton(onPressed: () {}, child: const Text('Later')),
          ),
        ),
      );

      // Act
      AnalytikaApp.stop();
      await tester.tap(find.text('Later'));

      // Assert
      expect(AnalytikaApp.isRunning.value, isFalse);
      expect(_taps(), isEmpty);
    },
    rageTaps: _rageTaps,
  );

  testAnalytika(
    description: 'an AnalytikaRoot leaves a running capture to its owner',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        AnalytikaRoot(
          child: _plainApp(
            home: Center(
              child: TextButton(onPressed: () {}, child: const Text('Once')),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Once'));

      // Act
      await tester.pumpWidget(const SizedBox());

      // Assert
      expect(_taps(), hasLength(1));
      expect(AnalytikaApp.isRunning.value, isTrue);
    },
    rageTaps: _rageTaps,
  );

  testAnalytika(
    description: 'an AnalytikaRoot stops the capture it started',
    body: (tester) async {
      // Arrange
      AnalytikaApp.stop();
      await tester.pumpWidget(AnalytikaRoot(child: _plainApp(home: const Text('Home'))));
      final isCapturingBefore = AnalytikaApp.isRunning.value;

      // Act
      await tester.pumpWidget(const SizedBox());

      // Assert
      expect(isCapturingBefore, isTrue);
      expect(AnalytikaApp.isRunning.value, isFalse);
    },
  );
}
