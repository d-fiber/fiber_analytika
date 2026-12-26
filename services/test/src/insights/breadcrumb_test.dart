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

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/analytika_matchers.dart';
import '../../support/insight_harness.dart';
import '../../support/read_harness.dart' show Heard, settle;

/// The names of the screens of [breadcrumbs].
List<String> _screens(AnalytikaBreadcrumbs breadcrumbs) =>
    breadcrumbs.screens.map((screen) => screen.screen.value).toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testInsight(
    description: 'nothing recorded gives no breadcrumb',
    body: () async {
      // Arrange
      await launch();

      // Act
      final breadcrumbs = Analytika.breadcrumbs.latest().value;

      // Assert
      expect(breadcrumbs, AnalytikaBreadcrumbs.none);
      expect(breadcrumbs.isEmpty, isTrue);
    },
  );

  testInsight(
    description: 'the last screens come the oldest first, with their times',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      wait(const Duration(seconds: 3));
      show(screen: '/list');
      wait(const Duration(seconds: 3));

      // Act
      show(screen: '/item');

      // Assert
      final screens = Analytika.breadcrumbs.latest(2).value.screens;
      expect(screens.map((screen) => screen.screen.value), ['/list', '/item']);
      expect(screens.first.exit, ScreenExit.covered);
      expect(screens.first.closedAt!.difference(screens.first.openedAt), const Duration(seconds: 3));
      expect(screens.last.closedAt, isNull);
    },
  );

  testInsight(
    description: 'the last taps keep their kind, target and screen',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/cart');
      tap(
        target: const AnalytikaTarget(label: 'pay', source: TargetSource.id),
      );
      tap(kind: InteractionKind.deadTap);

      // Act
      tap(kind: InteractionKind.rageTap, amount: 4);

      // Assert
      final taps = Analytika.breadcrumbs.latest().value.taps;
      expect(taps.map((tap) => tap.kind), [TapKind.tap, TapKind.deadTap]);
      expect(taps.first.target.label, 'pay');
      expect(taps.first.screen, const ScreenName('/cart'));
    },
  );

  testInsight(
    description:
        'the last taps hold every kind of tap and no other '
        'interaction',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      for (final kind in InteractionKind.values) {
        tap(kind: kind);
      }

      // Act
      final taps = Analytika.breadcrumbs.latest(50).value.taps;

      // Assert
      expect(taps.map((tap) => tap.kind), [for (final kind in InteractionKind.values) ?kind.tapKind]);
    },
  );

  testInsight(
    description: 'the breadcrumbs cross sessions and killed runs',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/before');
      await killAndRelaunch();

      // Act
      show(screen: '/after');

      // Assert
      expect(_screens(Analytika.breadcrumbs.latest().value), ['/before', '/after']);
    },
  );

  testInsight(
    description: 'a count of 0 gives nothing and a negative count fails',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');

      // Act
      final none = Analytika.breadcrumbs.latest(0).value;

      // Assert
      expect(none.isEmpty, isTrue);
      expect(() => Analytika.breadcrumbs.latest(-1).value, throwsAnalytika(AnalytikaErrorCode.invalidQuery));
    },
  );

  testInsight(
    description: 'the breadcrumbs hold names and times, never a position',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      tap(x: 0.123, y: 0.456);

      // Act
      final json = jsonEncode(Analytika.breadcrumbs.latest().value.toJson());

      // Assert
      expect(json, isNot(contains('0.123')));
      expect(json, isNot(contains('"x"')));
    },
  );

  testInsight(
    description: 'the stream adds the breadcrumbs as the user moves',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      final heard = Heard(Analytika.breadcrumbs.latest(1).stream);
      await settle();

      // Act
      show(screen: '/next');
      await settle();

      // Assert
      expect(heard.values.map(_screens), [
        ['/'],
        ['/next'],
      ]);
      await heard.cancel();
    },
  );
}
