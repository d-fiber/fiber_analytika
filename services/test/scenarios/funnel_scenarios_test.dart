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

import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/analytika_matchers.dart';
import '../support/sample_events.dart';
import '../support/scenario_harness.dart';

const AnalytikaEventName _started = AnalytikaEventName('checkout_started');
const AnalytikaEventName _paid = AnalytikaEventName('checkout_paid');

const SampleTrack _start = SampleTrack(_started);
const SampleTrack _pay = SampleTrack(_paid);

Funnel _checkout(Duration within) =>
    Funnel(steps: const [FunnelStep.event(_started), FunnelStep.event(_paid)], within: within);

void main() {
  group('funnel window', () {
    testScenario(
      description: 'a checkout started again later and paid within the window converts',
      body: (tester) async {
        // Arrange
        _start(const <String, Object?>{});
        await tester.pump(const Duration(minutes: 20));
        _start(const <String, Object?>{});
        await tester.pump(const Duration(minutes: 1));
        _pay(const <String, Object?>{});

        // Act
        final report = Analytika.reports.funnel(_checkout(const Duration(minutes: 10))).value;

        // Assert
        expect(report.steps.map((step) => step.reached), [1, 1]);
        expect(report.steps.last.averageTime, const Duration(minutes: 1));
      },
    );

    testScenario(
      description: 'a checkout paid after the window, never started again, does not convert',
      body: (tester) async {
        // Arrange
        _start(const <String, Object?>{});
        await tester.pump(const Duration(minutes: 20));
        _pay(const <String, Object?>{});

        // Act
        final report = Analytika.reports.funnel(_checkout(const Duration(minutes: 10))).value;

        // Assert
        expect(report.steps.map((step) => step.reached), [1, 0]);
      },
    );

    for (final within in const [Duration.zero, Duration(minutes: -1)]) {
      testScenario(
        description: 'a funnel with a window of $within is refused',
        body: (tester) async {
          // Arrange
          final funnel = _checkout(within);

          // Act
          void read() => Analytika.reports.funnel(funnel).value;

          // Assert
          expect(read, throwsAnalytika(AnalytikaErrorCode.invalidQuery));
        },
      );
    }
  });
}
