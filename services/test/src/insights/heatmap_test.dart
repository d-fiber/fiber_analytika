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

/// The heatmap of [screen].
TapHeatmap _of(String screen) => Analytika.screens.heatmap(ScreenName(screen)).value;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a position falls in the cell that holds it, the edges included', () {
    // Arrange
    const last = TapHeatmap.columns * TapHeatmap.rows - 1;

    // Act
    final corners = [
      TapHeatmap.cellOf(x: 0, y: 0),
      TapHeatmap.cellOf(x: 1, y: 1),
      TapHeatmap.cellOf(x: 0.5, y: 0.5),
      TapHeatmap.cellOf(x: 0.049, y: 0.024),
      TapHeatmap.cellOf(x: 0.05, y: 0.025),
    ];

    // Assert
    expect(corners, [0, last, 20 * TapHeatmap.columns + 10, 0, 21]);
  });

  testInsight(
    description: 'a screen never tapped has an empty heatmap',
    body: () async {
      // Arrange
      await launch();

      // Act
      final heatmap = _of('/');

      // Assert
      expect(heatmap, TapHeatmap.empty(const ScreenName('/')));
      expect(heatmap.isEmpty, isTrue);
      expect(heatmap.taps.counts, hasLength(800));
    },
  );

  testInsight(
    description: 'each tap lands in its cell as it is recorded',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');

      // Act
      tap(x: 0.01, y: 0.01);
      tap(x: 0.01, y: 0.01, kind: InteractionKind.doubleTap);
      tap(x: 0.99, y: 0.99, kind: InteractionKind.longPress);

      // Assert
      final taps = _of('/').taps;
      expect(taps.countAt(column: 0, row: 0), 2);
      expect(taps.countAt(column: 19, row: 39), 1);
      expect(taps.total, 3);
      expect(taps.peak, 2);
    },
  );

  testInsight(
    description: 'the dead and rage taps have their own grids',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');

      // Act
      tap(kind: InteractionKind.deadTap);
      tap(kind: InteractionKind.rageTap, amount: 4);

      // Assert
      final heatmap = _of('/');
      expect(heatmap.taps.total, 0);
      expect(heatmap.deadTaps.countAt(column: 10, row: 20), 1);
      expect(heatmap.rageTaps.countAt(column: 10, row: 20), 1);
    },
  );

  testInsight(
    description: 'each screen has its own heatmap',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/a');
      tap();

      // Act
      show(screen: '/b');
      tap();
      tap();

      // Assert
      expect(_of('/a').taps.total, 1);
      expect(_of('/b').taps.total, 2);
    },
  );

  testInsight(
    description: 'a tap with no screen on top is in no heatmap',
    body: () async {
      // Arrange
      await launch();

      // Act
      tap();

      // Assert
      expect(_of('/').isEmpty, isTrue);
    },
  );

  testInsight(
    description: 'the deletion of sessions takes their taps out',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      tap();
      tap();
      newSession();
      show(screen: '/');

      // Act
      Analytika.sessions.all.delete();
      tap();

      // Assert
      expect(_of('/').taps.total, 1);
    },
  );

  testInsight(
    description: 'the stream adds the heatmap after each tap',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      final heard = Heard(Analytika.screens.heatmap(const ScreenName('/')).stream);
      await settle();

      // Act
      tap();
      await settle();

      // Assert
      expect(heard.values.map((heatmap) => heatmap.taps.total), [0, 1]);
      await heard.cancel();
    },
  );
}
