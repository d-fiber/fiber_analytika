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
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/analytika_harness.dart';
import '../../../support/recorded.dart';

late BuildContext _home;

Route<Object?> _page(String name) => MaterialPageRoute<Object?>(
  settings: RouteSettings(name: name),
  builder: (_) => Scaffold(body: Text(name)),
);

Route<Object?> _dialog() => DialogRoute<Object?>(
  context: _home,
  builder: (_) => const AlertDialog(content: Text('Sure?')),
);

NavigatorState _navigator(WidgetTester tester) => tester.state<NavigatorState>(find.byType(Navigator));

Widget _app() => trackedApp(
  home: Builder(
    builder: (context) {
      _home = context;
      return const Scaffold(body: Text('Home'));
    },
  ),
);

List<String> _screens() => currentVisits().map((visit) => visit.screen.value).toList();

void main() {
  testAnalytika(
    description: 'a dialog that replaces a screen opens over the screen below, with no visit of its own',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(_app());
      unawaited(_navigator(tester).push(_page('/product')));
      await tester.pumpAndSettle();

      // Act
      unawaited(_navigator(tester).pushReplacement(_dialog()));
      await tester.pumpAndSettle();

      // Assert
      expect(_screens(), ['/', '/product', '/']);
      expect(currentVisits()[1].exit, ScreenExit.removed);
      final opened = currentInteractions().whereType<OverlayOpenedInteraction>();
      expect(opened.single.kind, OverlayKind.dialog);
    },
  );

  testAnalytika(
    description: 'a screen that replaces a dialog starts a visit arrived by replace',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(_app());
      unawaited(_navigator(tester).push(_dialog()));
      await tester.pumpAndSettle();

      // Act
      unawaited(_navigator(tester).pushReplacement(_page('/cart')));
      await tester.pumpAndSettle();

      // Assert
      expect(_screens(), ['/', '/cart']);
      expect(currentVisits().last.arrival, ScreenArrival.replace);
      expect(currentInteractions().whereType<OverlayClosedInteraction>(), hasLength(1));
    },
  );

  testAnalytika(
    description: 'going back from a screen that replaced a dialog shows the screen below',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(_app());
      unawaited(_navigator(tester).push(_dialog()));
      await tester.pumpAndSettle();
      unawaited(_navigator(tester).pushReplacement(_page('/cart')));
      await tester.pumpAndSettle();

      // Act
      _navigator(tester).pop();
      await tester.pumpAndSettle();

      // Assert
      expect(_screens(), ['/', '/cart', '/']);
      expect(currentVisits().last.arrival, ScreenArrival.back);
    },
  );

  testAnalytika(
    description: 'a dialog that replaces a dialog closes one overlay and opens another',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(_app());
      unawaited(_navigator(tester).push(_dialog()));
      await tester.pumpAndSettle();

      // Act
      unawaited(_navigator(tester).pushReplacement(_dialog()));
      await tester.pumpAndSettle();

      // Assert
      expect(_screens(), ['/']);
      expect(currentInteractions().whereType<OverlayOpenedInteraction>(), hasLength(2));
      expect(currentInteractions().whereType<OverlayClosedInteraction>(), hasLength(1));
    },
  );
}
