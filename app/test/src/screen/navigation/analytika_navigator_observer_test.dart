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
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/analytika_harness.dart';
import '../../../support/recorded.dart';

final class _ProductArguments implements TrackedArguments {
  final String productId;
  final String tab;

  const _ProductArguments({required this.productId, required this.tab});

  @override
  Map<String, Object?> get analytikaJson => {'tab': tab};
}

final class _Opener extends StatelessWidget {
  final String route;
  final Object? arguments;

  const _Opener({required this.route, this.arguments});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => Navigator.of(context).pushNamed(route, arguments: arguments),
        child: Text('Open $route'),
      ),
    ),
  );
}

void main() {
  Widget app() => trackedApp(
    home: const _Opener(
      route: '/product',
      arguments: _ProductArguments(productId: 'p-42', tab: 'reviews'),
    ),
    routes: {
      '/product': (_) => const _Opener(route: '/cart'),
      '/cart': (_) => const Scaffold(body: Text('Cart')),
      '/plain': (_) => const Scaffold(body: Text('Plain')),
    },
  );

  testAnalytika(
    description: 'each screen pushed is a visit of the path',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(app());

      // Act
      await tester.tap(find.text('Open /product'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open /cart'));
      await tester.pumpAndSettle();

      // Assert
      final visits = currentVisits();
      expect(visits.map((visit) => visit.screen.value), ['/', '/product', '/cart']);
      expect(visits.map((visit) => visit.depth), [1, 2, 3]);
      expect(visits.map((visit) => visit.position), [1, 2, 3]);
      expect(visits.first.exit, ScreenExit.covered);
      expect(visits.last.exit, isNull);
    },
  );

  testAnalytika(
    description: 'only tracked arguments are recorded',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(app());

      // Act
      await tester.tap(find.text('Open /product'));
      await tester.pumpAndSettle();

      // Assert
      final visits = currentVisits();
      expect(visits.last.arguments, {'tab': 'reviews'});
      expect(visits.first.arguments, isNull);
    },
  );

  testAnalytika(
    description: 'going back closes the visit and starts one below',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(app());
      await tester.tap(find.text('Open /product'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 7));

      // Act
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      // Assert
      final visits = currentVisits();
      expect(visits.map((visit) => visit.screen.value), ['/', '/product', '/']);
      expect(visits[1].exit, ScreenExit.back);
      expect(visits[2].arrival, ScreenArrival.back);
      expect(visits[1].activeTime, greaterThanOrEqualTo(const Duration(seconds: 7)));
    },
  );

  testAnalytika(
    description: 'a pushed screen gets the time to its first frame',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(app());

      // Act
      await tester.tap(find.text('Open /product'));
      await tester.pumpAndSettle();

      // Assert
      expect(currentVisits().last.firstFrame, isNotNull);
    },
  );

  testAnalytika(
    description: 'a dialog closed by its barrier is told apart',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        trackedApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                routeSettings: const RouteSettings(name: 'confirm'),
                builder: (_) => const AlertDialog(content: Text('Sure?')),
              ),
              child: const Text('Ask'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Ask'));
      await tester.pumpAndSettle();

      // Act
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      // Assert
      final closed = currentInteractions().whereType<OverlayClosedInteraction>().single;
      expect(closed.overlay, const ScreenName('confirm'));
      expect(closed.kind, OverlayKind.dialog);
      expect(closed.dismissal, OverlayDismissal.barrierTap);
      expect(currentVisits(), hasLength(1));
    },
  );

  testAnalytika(
    description: 'a dialog closed by its button is told apart',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        trackedApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  actions: [TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('OK'))],
                ),
              ),
              child: const Text('Ask'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Ask'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));

      // Act
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // Assert
      final opened = currentInteractions().whereType<OverlayOpenedInteraction>().single;
      final closed = currentInteractions().whereType<OverlayClosedInteraction>().single;
      expect(opened.kind, OverlayKind.dialog);
      expect(closed.dismissal, OverlayDismissal.button);
      expect(closed.openFor, greaterThanOrEqualTo(const Duration(seconds: 2)));
    },
  );

  testAnalytika(
    description: 'a bottom sheet swiped down is told apart',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        trackedApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (_) => const SizedBox(height: 300, child: Center(child: Text('Filters'))),
                ),
                child: const Text('Filter'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Filter'));
      await tester.pumpAndSettle();

      // Act
      await tester.drag(find.text('Filters'), const Offset(0, 400));
      await tester.pumpAndSettle();

      // Assert
      final closed = currentInteractions().whereType<OverlayClosedInteraction>().single;
      expect(closed.kind, OverlayKind.bottomSheet);
      expect(closed.dismissal, OverlayDismissal.swipe);
    },
  );

  testAnalytika(
    description: 'a dialog closed by the code is told apart',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        trackedApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const AlertDialog(content: Text('Wait')),
              ),
              child: const Text('Ask'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Ask'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));

      // Act
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      // Assert
      final closed = currentInteractions().whereType<OverlayClosedInteraction>().single;
      expect(closed.dismissal, OverlayDismissal.other);
    },
  );

  testAnalytika(
    description: 'a replaced screen ends its visit as replaced',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(app());

      // Act
      tester.state<NavigatorState>(find.byType(Navigator)).pushReplacementNamed<void, void>('/plain');
      await tester.pumpAndSettle();

      // Assert
      final visits = currentVisits();
      expect(visits.first.exit, ScreenExit.replaced);
      expect(visits.last.arrival, ScreenArrival.replace);
      expect(visits.last.screen, const ScreenName('/plain'));
    },
  );
}
