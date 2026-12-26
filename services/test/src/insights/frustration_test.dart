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
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/insight_harness.dart';
import '../../support/read_harness.dart' show Heard, settle;
import '../../support/seed_screens.dart';

/// The frustration of [screen].
ScreenFrustration _of(String screen) => Analytika.screens.frustration(ScreenName(screen)).value;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the points weigh each sign as documented', () {
    // Arrange
    const score = FrustrationScore(rageTaps: 1, deadTaps: 2, errors: 3, quickBacks: 4, pingPongs: 5);

    // Act
    final points = score.points;

    // Assert
    expect(points, 3 * 1 + 1 * 2 + 2 * 3 + 2 * 4 + 2 * 5);
    expect(FrustrationScore.zero.points, 0);
  });

  testInsight(
    description: 'a screen never visited has no frustration',
    body: () async {
      // Arrange
      await launch();

      // Act
      final frustration = _of('/none');

      // Assert
      expect(frustration, const ScreenFrustration.none(ScreenName('/none')));
      expect(frustration.pointsPerVisit, 0);
    },
  );

  testInsight(
    description: 'the visit in progress counts its taps and errors live',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/form');

      // Act
      tap(kind: InteractionKind.rageTap, amount: 4);
      tap(kind: InteractionKind.deadTap);
      Analytika.interactions.errorShown(const AnalytikaId('refused'));
      seedFieldError();

      // Assert
      expect(
        Analytika.screens.current.frustration.value,
        const FrustrationScore(rageTaps: 1, deadTaps: 1, errors: 2, quickBacks: 0, pingPongs: 0),
      );
      expect(Analytika.screens.current.frustration.value!.points, 8);
    },
  );

  testInsight(
    description: 'a visit closed by a back under two seconds is a quick back',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      show(screen: '/details');
      wait(const Duration(milliseconds: 1999));

      // Act
      back('/');

      // Assert
      final details = _of('/details');
      expect(details.total.quickBacks, 1);
      expect(details.pointsPerVisit, FrustrationScore.quickBackWeight);
    },
  );

  testInsight(
    description: 'a visit of exactly two seconds is not a quick back',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      show(screen: '/details');
      wait(FrustrationScore.quickBackLimit);

      // Act
      back('/');

      // Assert
      expect(_of('/details').total.quickBacks, 0);
    },
  );

  testInsight(
    description: 'a quick visit left forward is not a quick back',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');

      // Act
      show(screen: '/next');

      // Assert
      expect(_of('/').total.quickBacks, 0);
    },
  );

  testInsight(
    description: 'a loop of two screens counts on each visit that closes it',
    body: () async {
      // Arrange
      await launch();

      // Act
      walk(['/a', '/b', '/a', '/b', '/a']);

      // Assert
      expect(_of('/b').total.pingPongs, 1);
      expect(_of('/a').total.pingPongs, 1);
      final visits = Analytika.screens.visits(currentId()).value;
      expect(visits.map((visit) => visit.isPingPong), [false, false, false, true, true]);
    },
  );

  testInsight(
    description: 'a loop broken by a third screen is no ping-pong',
    body: () async {
      // Arrange
      await launch();

      // Act
      walk(['/a', '/b', '/c', '/b']);

      // Assert
      expect(_of('/b').total.pingPongs, 0);
    },
  );

  testInsight(
    description: 'a loop does not span two sessions',
    body: () async {
      // Arrange
      await launch();
      walk(['/a', '/b']);
      newSession();

      // Act
      walk(['/a', '/b']);

      // Assert
      expect(_of('/b').total.pingPongs, 0);
    },
  );

  testInsight(
    description: 'the screen adds up its visits, in its statistics too',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/form');
      tap(kind: InteractionKind.rageTap, amount: 4);
      show(screen: '/other');

      // Act
      show(screen: '/form');
      tap(kind: InteractionKind.deadTap);

      // Assert
      final frustration = _of('/form');
      expect(frustration.visits, 2);
      expect(frustration.total.points, 4);
      expect(frustration.pointsPerVisit, 2);
      expect(Analytika.screens.key(const ScreenName('/form')).value.frustration, frustration.total);
    },
  );

  testInsight(
    description: 'the stream of the visit adds each new score',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/form');
      final heard = Heard(Analytika.screens.current.frustration.stream);
      await settle();

      // Act
      tap(kind: InteractionKind.deadTap);
      await settle();
      tap();
      await settle();

      // Assert
      expect(heard.values.map((score) => score?.points), [0, 1]);
      await heard.cancel();
    },
  );
}
