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

import 'dart:ui';

import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/insight_harness.dart';
import '../../support/read_harness.dart' show Heard, settle;
import '../../support/seed_screens.dart';

/// The exit screens now.
List<ExitScreen> _exits() => Analytika.reports.exits.value;

/// Sends the app to the background for [away], then brings it back.
void _away(Duration away) {
  final binding = TestWidgetsFlutterBinding.instance..handleAppLifecycleStateChanged(AppLifecycleState.paused);
  wait(away);
  binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testInsight(
    description: 'no ended session gives no exit screen',
    body: () async {
      // Arrange
      await launch();
      walk(['/', '/cart']);

      // Act
      final exits = _exits();

      // Assert
      expect(exits, isEmpty);
    },
  );

  testInsight(
    description: 'a session closed with the app ends on its last screen',
    body: () async {
      // Arrange
      await launch();
      walk(['/', '/cart']);

      // Act
      await relaunch();

      // Assert
      final exit = _exits().single;
      expect(exit.screen, const ScreenName('/cart'));
      expect(exit.sessions, 1);
      expect(exit.share, 1);
      expect(exit.endings, {SessionEnding.closed: 1});
    },
  );

  testInsight(
    description: 'a long time in the background ends on that screen',
    body: () async {
      // Arrange
      await launch();
      walk(['/', '/pay']);

      // Act
      _away(const Duration(hours: 1));

      // Assert
      expect(_exits().single.endings, {SessionEnding.background: 1});
      expect(_exits().single.screen, const ScreenName('/pay'));
    },
  );

  testInsight(
    description: 'a short trip to the background ends nothing',
    body: () async {
      // Arrange
      await launch();
      walk(['/', '/pay']);

      // Act
      _away(const Duration(minutes: 1));

      // Assert
      expect(_exits(), isEmpty);
    },
  );

  testInsight(
    description: 'a run killed in the foreground ends as stopped',
    body: () async {
      // Arrange
      await launch();
      walk(['/', '/crash']);

      // Act
      await killAndRelaunch();

      // Assert
      expect(_exits().single.endings, {SessionEnding.stopped: 1});
    },
  );

  testInsight(
    description: 'a run killed in the background ends in the background',
    body: () async {
      // Arrange
      await launch();
      walk(['/', '/list']);

      // Act
      await killAndRelaunch(isInBackground: true);

      // Assert
      expect(_exits().single.endings, {SessionEnding.background: 1});
    },
  );

  testInsight(
    description: 'a session that left its last screen ends navigated away',
    body: () async {
      // Arrange
      await launch();
      walk(['/', '/about']);
      seedScreen(screen: null, exit: ScreenExit.back, arrival: ScreenArrival.back);

      // Act
      newSession(isScreenKept: true);

      // Assert
      expect(_exits().single.screen, const ScreenName('/about'));
      expect(_exits().single.endings, {SessionEnding.navigatedAway: 1});
    },
  );

  testInsight(
    description: 'the exits are ranked, with their share and endings',
    body: () async {
      // Arrange
      await launch();
      walk(['/', '/cart']);
      await relaunch();
      walk(['/', '/cart']);
      await killAndRelaunch();
      walk(['/home']);

      // Act
      await relaunch();

      // Assert
      final exits = _exits();
      expect(exits.map((exit) => exit.screen.value), ['/cart', '/home']);
      expect(exits.first.sessions, 2);
      expect(exits.first.share, closeTo(2 / 3, 1e-9));
      expect(exits.first.endings, {SessionEnding.closed: 1, SessionEnding.stopped: 1});
    },
  );

  testInsight(
    description: 'the stream adds the exit when a session ends',
    body: () async {
      // Arrange
      await launch();
      walk(['/', '/cart']);
      final heard = Heard(Analytika.reports.exits.stream);
      await settle();

      // Act
      tap();
      await settle();
      newSession();
      await settle();

      // Assert
      expect(heard.values.map((exits) => exits.length), [0, 1]);
      await heard.cancel();
    },
  );
}
