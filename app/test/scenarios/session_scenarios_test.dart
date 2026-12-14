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

import 'dart:async';

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_app_analytika/fiber_app_analytika.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/recorded.dart';
import '../support/scenario_harness.dart';

Widget _routedApp(GlobalKey<NavigatorState> navigator) => MaterialApp(
  navigatorKey: navigator,
  navigatorObservers: [AnalytikaNavigatorObserver()],
  home: const Text('Home'),
  routes: {'/a': (_) => const Text('A'), '/b': (_) => const Text('B'), '/c': (_) => const Text('C')},
);

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pumpAndSettle();
}

List<String> _path() => latestVisits().map((visit) => visit.screen.value).toList();

void main() {
  group('lifecycle', () {
    testScenario(
      description:
          'a screen pushed in the background counts only the time '
          'after the return',
      body: (tester) async {
        // Arrange
        final navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(_routedApp(navigator));
        goToBackground(tester);
        unawaited(navigator.currentState!.pushNamed('/a'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 10));

        // Act
        comeBack(tester);
        await tester.pump(const Duration(seconds: 3));

        // Assert
        expect(latestVisits().last.screen, const ScreenName('/a'));
        expect(latestVisits().last.activeTime, const Duration(seconds: 3));
      },
    );
  });

  group('navigation', () {
    testScenario(
      description:
          'a screen replaced on top leaves as replaced and the new one '
          'arrives as a replacement',
      body: (tester) async {
        // Arrange
        final navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(_routedApp(navigator));
        unawaited(navigator.currentState!.pushNamed('/a'));
        await _settle(tester);

        // Act
        unawaited(navigator.currentState!.pushReplacementNamed('/b'));
        await _settle(tester);

        // Assert
        final visits = latestVisits();
        expect(_path(), ['/', '/a', '/b']);
        expect(visits[1].exit, ScreenExit.replaced);
        expect(visits[2].arrival, ScreenArrival.replace);
        expect(visits[2].depth, 2);
      },
    );

    testScenario(
      description: 'a screen removed below the top starts no visit',
      body: (tester) async {
        // Arrange
        final navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(_routedApp(navigator));
        unawaited(navigator.currentState!.pushNamed('/a'));
        await _settle(tester);
        unawaited(navigator.currentState!.pushNamed('/b'));
        await _settle(tester);
        final routeA = ModalRoute.of(tester.element(find.text('A', skipOffstage: false)))!;

        // Act
        navigator.currentState!.removeRoute(routeA);
        await _settle(tester);
        navigator.currentState!.pop();
        await _settle(tester);

        // Assert
        expect(_path(), ['/', '/a', '/b', '/']);
        expect(latestVisits().last.arrival, ScreenArrival.back);
      },
    );

    testScenario(
      description: 'the screen on top removed leaves as removed',
      body: (tester) async {
        // Arrange
        final navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(_routedApp(navigator));
        unawaited(navigator.currentState!.pushNamed('/a'));
        await _settle(tester);
        final routeA = ModalRoute.of(tester.element(find.text('A', skipOffstage: false)))!;

        // Act
        navigator.currentState!.removeRoute(routeA);
        await _settle(tester);

        // Assert
        expect(_path(), ['/', '/a', '/']);
        expect(latestVisits()[1].exit, ScreenExit.removed);
      },
    );

    testScenario(
      description:
          'a push that removes every screen below gives one visit to '
          'the new screen',
      body: (tester) async {
        // Arrange
        final navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(_routedApp(navigator));
        unawaited(navigator.currentState!.pushNamed('/a'));
        await _settle(tester);

        // Act
        unawaited(navigator.currentState!.pushNamedAndRemoveUntil('/c', (_) => false));
        await _settle(tester);

        // Assert
        expect(_path(), ['/', '/a', '/c']);
        expect(latestVisits().last.depth, 1);
      },
    );

    testScenario(
      description: 'a dialog starts no visit and is recorded as an overlay',
      body: (tester) async {
        // Arrange
        final navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(_routedApp(navigator));
        unawaited(
          showDialog<void>(
            context: navigator.currentContext!,
            builder: (_) => const AlertDialog(content: Text('Sure?')),
          ),
        );
        await _settle(tester);

        // Act
        await tester.tapAt(const Offset(5, 5));
        await _settle(tester);

        // Assert
        expect(_path(), ['/']);
        final closed = latestInteractions().whereType<OverlayClosedInteraction>().single;
        expect(closed.kind, OverlayKind.dialog);
        expect(closed.dismissal, OverlayDismissal.barrierTap);
      },
    );

    testScenario(
      description:
          'a bottom sheet closed by the code long after the last '
          'gesture is closed by something else',
      body: (tester) async {
        // Arrange
        final navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(_routedApp(navigator));
        unawaited(
          showModalBottomSheet<void>(
            context: navigator.currentContext!,
            builder: (_) => const SizedBox(height: 200, child: Text('Sheet')),
          ),
        );
        await _settle(tester);
        await tester.pump(const Duration(seconds: 5));

        // Act
        navigator.currentState!.pop();
        await _settle(tester);

        // Assert
        final closed = latestInteractions().whereType<OverlayClosedInteraction>().single;
        expect(closed.kind, OverlayKind.bottomSheet);
        expect(closed.dismissal, OverlayDismissal.other);
        expect(closed.openFor, greaterThanOrEqualTo(const Duration(seconds: 5)));
      },
    );

    testScenario(
      description:
          'a nested navigator with its own observer records its own '
          'screens at its own depth',
      body: (tester) async {
        // Arrange
        final inner = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          scenarioApp(
            Navigator(
              key: inner,
              observers: [AnalytikaNavigatorObserver()],
              onGenerateRoute: (settings) =>
                  MaterialPageRoute<void>(settings: settings, builder: (_) => Text('Inner ${settings.name}')),
            ),
          ),
        );

        // Act
        unawaited(inner.currentState!.pushNamed('/inner/detail'));
        await _settle(tester);

        // Assert
        expect(_path(), ['/', '/', '/inner/detail']);
        expect(latestVisits().map((visit) => visit.depth), [1, 1, 2]);
      },
    );

    testScenario(
      description: 'screens with no name share the name of their route type',
      body: (tester) async {
        // Arrange
        final navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(_routedApp(navigator));

        // Act
        unawaited(navigator.currentState!.push(MaterialPageRoute<void>(builder: (_) => const Text('One'))));
        await _settle(tester);
        unawaited(navigator.currentState!.push(MaterialPageRoute<void>(builder: (_) => const Text('Two'))));
        await _settle(tester);

        // Assert
        final names = _path().skip(1).toSet();
        expect(names, hasLength(1));
        expect(names.single, startsWith('MaterialPageRoute'));
      },
    );

    testScenario(
      description: 'a route name is recorded as it is, ids included',
      body: (tester) async {
        // Arrange
        final navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigator,
            navigatorObservers: [AnalytikaNavigatorObserver()],
            home: const Text('Home'),
            onGenerateRoute: (settings) =>
                MaterialPageRoute<void>(settings: settings, builder: (_) => const Text('Order')),
          ),
        );

        // Act
        unawaited(navigator.currentState!.pushNamed('/orders/8812'));
        await _settle(tester);

        // Assert
        expect(_path().last, '/orders/8812');
      },
    );
  });
}
