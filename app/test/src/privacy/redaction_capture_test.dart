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

import 'package:fiber_app_analytika/fiber_app_analytika.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/analytika_harness.dart';
import '../../support/recorded.dart';

NavigatorState _navigator(WidgetTester tester) => tester.state<NavigatorState>(find.byType(Navigator));

Widget _routes() => trackedApp(
  home: const Scaffold(body: Text('Home')),
  onGenerateRoute: (settings) => MaterialPageRoute<Object?>(
    settings: settings,
    builder: (_) => Scaffold(body: Text(settings.name ?? '')),
  ),
);

Widget _button({required Key key}) => trackedApp(
  home: Scaffold(
    body: Center(
      child: ElevatedButton(key: key, onPressed: () {}, child: const Text('Open')),
    ),
  ),
);

List<String> _tapLabels() => [for (final tap in currentInteractions().whereType<TapInteraction>()) tap.target.label];

void main() {
  tearDown(() {
    AnalytikaApp.describer = null;
    AnalytikaApp.isRedactingPersonalData = true;
  });

  testAnalytika(
    description: 'a route name holding an email address is recorded redacted, without its query',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(_routes());

      // Act
      unawaited(_navigator(tester).pushNamed('/users/jane.doe@example.com?tab=orders'));
      await tester.pumpAndSettle();

      // Assert
      expect(currentVisits().last.screen, const ScreenName('/users/<redacted>'));
    },
  );

  testAnalytika(
    description: 'a parameter holding a percent-encoded email address is left out',
    body: (tester) async {
      // Arrange
      AnalytikaApp.describer = (settings) => const ScreenDescription(
        name: ScreenName('/users/:email'),
        parameters: [
          ScreenParameter(
            name: ScreenParameterName('email'),
            value: 'jane.doe%40example.com',
            source: ScreenParameterSource.path,
          ),
          ScreenParameter(name: ScreenParameterName('tab'), value: 'orders', source: ScreenParameterSource.query),
        ],
      );
      await tester.pumpWidget(_routes());

      // Act
      unawaited(_navigator(tester).pushNamed('/users/x'));
      await tester.pumpAndSettle();

      // Assert
      final parameters = currentVisits().last.parameters;
      expect([for (final parameter in parameters) parameter.name.value], ['tab']);
    },
  );

  testAnalytika(
    description: 'a tap on a widget keyed by an email address is named without it',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(_button(key: const ValueKey<String>('jane.doe@example.com')));

      // Act
      await tester.tap(find.text('Open'));

      // Assert
      expect(_tapLabels(), ['<redacted>']);
    },
  );

  testAnalytika(
    description: 'a tap under a semantics label holding a phone number is named without it',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        trackedApp(
          home: Scaffold(
            body: Center(
              child: Semantics(
                label: 'Call +33 6 12 34 56 78',
                child: ElevatedButton(onPressed: () {}, child: const Text('Call')),
              ),
            ),
          ),
        ),
      );

      // Act
      await tester.tap(find.text('Call'));

      // Assert
      expect(_tapLabels(), ['Call <redacted>']);
    },
  );

  testAnalytika(
    description: 'with the redaction turned off, the names and labels are recorded as they are',
    body: (tester) async {
      // Arrange
      AnalytikaApp.isRedactingPersonalData = false;
      await tester.pumpWidget(_button(key: const ValueKey<String>('jane.doe@example.com')));

      // Act
      await tester.tap(find.text('Open'));

      // Assert
      expect(_tapLabels(), ['jane.doe@example.com']);
    },
  );
}
