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

import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/sample_events.dart';
import '../support/scenario_harness.dart';

/// An event numbered [index].
final class _Numbered extends AnalytikaEvent {
  final int index;

  const _Numbered(this.index);

  @override
  AnalytikaEventName get name => const AnalytikaEventName('numbered');

  @override
  Map<String, Object?> toJson() => {'index': index, 'method': 'card'};
}

void main() {
  testScenario(
    description:
        'a hundred thousand events are stored, read and exported '
        'within a generous budget',
    body: (tester) async {
      // Arrange
      final store = Stopwatch()..start();
      for (var i = 0; i < 100000; i++) {
        Analytika.events.track(_Numbered(i));
      }
      store.stop();

      // Act
      final export = Stopwatch()..start();
      final json = Analytika.share.toJson();
      export.stop();
      final read = Stopwatch()..start();
      final indicators = Analytika.reports.indicators.value;
      final funnel = Analytika.reports
          .funnel(
            const Funnel(
              steps: [FunnelStep.event(AnalytikaEventName('numbered')), FunnelStep.event(CartPaid.eventName)],
            ),
          )
          .value;
      read.stop();

      // Assert
      final session =
          ((jsonDecode(json) as Map<String, Object?>)['sessions']! as List<Object?>).single! as Map<String, Object?>;
      expect(session['events']! as List<Object?>, hasLength(100000));
      expect(indicators.eventCounts[const AnalytikaEventName('numbered')], 100000);
      expect(funnel.steps.first.reached, 1);
      expect(store.elapsed, lessThan(const Duration(seconds: 60)));
      expect(export.elapsed, lessThan(const Duration(seconds: 60)));
      expect(read.elapsed, lessThan(const Duration(seconds: 30)));
      debugPrint(
        '100k events: store ${store.elapsedMilliseconds} ms, export '
        '${export.elapsedMilliseconds} ms (${json.length} chars), indicators '
        'and funnel ${read.elapsedMilliseconds} ms',
      );
    },
  );
}
