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

import 'dart:io';

import 'package:clock/clock.dart';
import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:fiber_services_analytika/src/analytika_state.dart';
import 'package:fiber_services_analytika/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../../support/fake_clock.dart';
import '../../../support/restart_session.dart';
import '../../../support/sample_events.dart';
import '../../../support/seed_screens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const cart = ScreenName('/cart');
  const home = ScreenName('/home');
  const checkout = AnalytikaId('checkout');
  const funnel = Funnel(
    steps: [FunnelStep.screen(cart), FunnelStep.tap(checkout), FunnelStep.event(CartPaid.eventName)],
  );

  late FakeClock time;
  late Directory folder;

  Future<T> at<T>(Future<T> Function() body) => withClock(time.clock, body);

  Future<void> initialize() =>
      at(() => startAnalytikaForTest(database: sqlite3.open(p.join(folder.path, 'app.sqlite'))));

  void show(ScreenName screen) => withClock(time.clock, () => seedScreen(screen: screen));

  void tap(AnalytikaId target) => withClock(
    time.clock,
    () => AnalytikaState.recorder!.interaction(
      draft: InteractionDraft(
        kind: InteractionKind.tap,
        target: AnalytikaTarget(label: target.name, source: TargetSource.id),
        x: 0.5,
        y: 0.5,
      ),
    ),
  );

  void track(AnalytikaEvent event) => withClock(time.clock, () => Analytika.events.track(event));

  void newSession() => withClock(time.clock, () {
    endSession();
    seedScreen(screen: null, exit: ScreenExit.back, arrival: ScreenArrival.back);
    startSession();
  });

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('analytika_queries');
    time = FakeClock(DateTime(2026, 11, 2, 10));
    await initialize();
  });

  tearDown(() async {
    await Analytika.dispose();
    folder.deleteSync(recursive: true);
  });

  group('funnel', () {
    test('a session that follows the steps in order reaches each one', () {
      // Arrange
      show(cart);
      time.advance(const Duration(seconds: 10));
      tap(checkout);
      time.advance(const Duration(seconds: 20));
      track(const CartPaid(items: 1, method: PaymentMethod.card));

      // Act
      final report = Analytika.reports.funnel(funnel).value;

      // Assert
      expect(report.sessions, 1);
      expect(report.steps.map((step) => step.reached), [1, 1, 1]);
      expect(report.steps[1].averageTime, const Duration(seconds: 10));
      expect(report.steps[2].medianTime, const Duration(seconds: 20));
      expect(report.steps.last.conversion, 1);
    });

    test('the drop-off of each step counts the sessions that stopped', () {
      // Arrange
      show(cart);
      time.advance(const Duration(seconds: 1));
      tap(checkout);
      time.advance(const Duration(seconds: 1));
      track(const CartPaid(items: 1, method: PaymentMethod.card));
      newSession();
      show(cart);
      time.advance(const Duration(seconds: 1));
      tap(checkout);
      newSession();
      show(cart);
      newSession();
      show(home);

      // Act
      final report = Analytika.reports.funnel(funnel).value;

      // Assert
      expect(report.sessions, 4);
      expect(report.steps.map((step) => step.reached), [3, 2, 1]);
      expect(report.steps.map((step) => step.dropOff), [0, 1, 1]);
      expect(report.steps[1].conversion, closeTo(2 / 3, 0.001));
    });

    test('a step reached before the step before it does not count', () {
      // Arrange
      tap(checkout);
      time.advance(const Duration(seconds: 1));
      show(cart);
      time.advance(const Duration(seconds: 1));
      track(const CartPaid(items: 1, method: PaymentMethod.card));

      // Act
      final report = Analytika.reports.funnel(funnel).value;

      // Assert
      expect(report.steps.map((step) => step.reached), [1, 0, 0]);
    });

    test('a step reached after the time limit does not count', () {
      // Arrange
      show(cart);
      time.advance(const Duration(minutes: 1));
      tap(checkout);
      time.advance(const Duration(minutes: 10));
      track(const CartPaid(items: 1, method: PaymentMethod.card));

      // Act
      final report = Analytika.reports.funnel(Funnel(steps: funnel.steps, within: const Duration(minutes: 5))).value;

      // Assert
      expect(report.steps.map((step) => step.reached), [1, 1, 0]);
    });
  });

  group('indicators', () {
    test('the screens are ranked by active time and by exit', () {
      // Arrange
      show(home);
      time.advance(const Duration(seconds: 30));
      show(cart);
      time.advance(const Duration(seconds: 5));
      newSession();
      show(cart);
      time.advance(const Duration(seconds: 50));
      newSession();
      show(home);

      // Act
      final indicators = withClock(time.clock, () => Analytika.reports.indicators.value);

      // Assert
      expect(indicators.topExitScreens.single.screen, cart);
      expect(indicators.topExitScreens.single.count, 2);
      expect(indicators.topScreens.first.screen, cart);
      expect(indicators.topScreens.first.visits, 2);
    });

    test('the use of the features is counted', () {
      // Arrange
      track(const ProductAdded());
      track(const ProductAdded());
      track(const CartPaid(items: 2, method: PaymentMethod.card));
      tap(checkout);

      // Act
      final indicators = withClock(time.clock, () => Analytika.reports.indicators.value);

      // Assert
      expect(indicators.eventCounts, {ProductAdded.eventName: 2, CartPaid.eventName: 1});
      expect(indicators.tapCounts, {checkout: 1});
    });

    test('the rage and dead taps are counted', () {
      // Arrange
      withClock(time.clock, () {
        AnalytikaState.recorder!
          ..interaction(draft: const InteractionDraft(kind: InteractionKind.deadTap))
          ..interaction(draft: const InteractionDraft(kind: InteractionKind.rageTap));
      });

      // Act
      final indicators = withClock(time.clock, () => Analytika.reports.indicators.value);

      // Assert
      expect(indicators.deadTaps, 1);
      expect(indicators.rageTaps, 1);
    });

    test('the active days and the retention follow the calendar', () async {
      // Arrange
      await at(Analytika.dispose);
      time.advance(const Duration(days: 1));
      await initialize();
      await at(Analytika.dispose);
      time.advance(const Duration(days: 9));

      // Act
      await initialize();
      final indicators = withClock(time.clock, () => Analytika.reports.indicators.value);

      // Assert
      expect(indicators.sessionCount, 3);
      expect(indicators.activeDays, 3);
      expect(indicators.retention, {
        RetentionDay.day1: RetentionStatus.retained,
        RetentionDay.day7: RetentionStatus.notRetained,
        RetentionDay.day30: RetentionStatus.pending,
      });
    });
  });

  test('the frames of a screen are counted against the budget', () {
    // Arrange
    show(cart);

    // Act
    seedFrames(frames: 3, janky: 1, worst: const Duration(milliseconds: 40));
    Analytika.interactions.errorShown(const AnalytikaId('offline'));
    Analytika.interactions.retried(const AnalytikaId('reload'));

    // Assert
    final performance = Analytika.screens.performance.value.single;
    expect(performance.screen, cart);
    expect(performance.frames, 3);
    expect(performance.jankyFrames, 1);
    expect(performance.worstFrame, const Duration(milliseconds: 40));
    expect(performance.errors, 1);
    expect(performance.retries, 1);
  });
}
