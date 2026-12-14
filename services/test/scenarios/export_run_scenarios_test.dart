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
import 'package:flutter_test/flutter_test.dart';

import '../support/run_harness.dart';
import '../support/seed_screens.dart';

void main() {
  testRun(
    description:
        'the export holds the runs, their timeline and the details of '
        'the visits',
    body: (tester) async {
      // Arrange
      seedScreen(
        screen: const ScreenName('/shop'),
        parameters: const [
          ScreenParameter(name: ScreenParameterName('tab'), value: 'new', source: ScreenParameterSource.query),
        ],
      );
      seedScroll(scrollable: const ScrollableName('primary'), percent: 40);
      seedSections([const SectionName('s0')]);
      runDevice.batteries
        ..add(battery(level: 30))
        ..add(battery(level: 29));
      await tester.pump(const Duration(seconds: 2));

      // Act
      final json = jsonDecode(Analytika.share.toJson()) as Map<String, Object?>;

      // Assert
      expect(json['version'], 4);
      final run = (json['runs']! as List<Object?>).single! as Map<String, Object?>;
      expect((run['totals']! as Map<String, Object?>)['batteryConsumed'], 1);
      final timeline = run['timeline']! as List<Object?>;
      expect((timeline.single! as Map<String, Object?>)['kind'], 'batteryLevel');
      final session = (json['sessions']! as List<Object?>).single! as Map<String, Object?>;
      expect(session['runId'], run['id']);
      final visit = (session['visits']! as List<Object?>).single! as Map<String, Object?>;
      expect(visit['screen'], '/shop');
      expect(visit['parameters'], [
        {'name': 'tab', 'value': 'new', 'source': 'query'},
      ]);
      expect(visit['scrolls'], isNotEmpty);
      expect(visit['sections'], isNotEmpty);
      expect(visit['visibleMs'], greaterThan(0));
    },
  );
}
