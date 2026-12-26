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
import 'package:fiber_app_analytika/fiber_app_analytika.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/recorded.dart';
import '../support/recording_harness.dart';
import '../support/scenario_harness.dart';

Widget _buttons() => scenarioApp(
  Scaffold(
    body: ListView(
      children: [
        for (var i = 0; i < 30; i++)
          Tracked(
            id: AnalytikaId('button_$i'),
            child: TextButton(onPressed: () {}, child: Text('Button $i')),
          ),
      ],
    ),
  ),
);

Future<Duration> _timeTaps({required WidgetTester tester, required int count}) async {
  final position = tester.getCenter(find.text('Button 3'));
  final stopwatch = Stopwatch()..start();
  for (var i = 0; i < count; i++) {
    await tester.tapAt(position);
    await tester.pump(const Duration(seconds: 2));
  }
  return stopwatch.elapsed;
}

void main() {
  testScenario(
    description: 'ten thousand taps are captured within a generous budget',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(_buttons());

      // Act
      final took = await _timeTaps(tester: tester, count: 10000);

      // Assert
      expect(rawRows('analytika_interactions'), hasLength(10000));
      expect(took, lessThan(const Duration(seconds: 90)));
      debugPrint('10k taps: ${took.inMilliseconds} ms');
    },
  );

  testScenario(
    description: 'the capture adds less than a millisecond to a tap',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(_buttons());
      await _timeTaps(tester: tester, count: 200);
      final captured = await _timeTaps(tester: tester, count: 2000);
      AnalytikaApp.stop();

      // Act
      final plain = await _timeTaps(tester: tester, count: 2000);

      // Assert
      final overhead = (captured - plain) ~/ 2000;
      expect(overhead, lessThan(const Duration(milliseconds: 1)));
      debugPrint(
        'per tap: ${captured.inMicroseconds ~/ 2000} µs captured, '
        '${plain.inMicroseconds ~/ 2000} µs plain',
      );
    },
  );

  testWidgets('ten thousand taps before the services start keep only the '
      'last ones the buffer holds', (tester) async {
    // Arrange
    AnalytikaApp.start();
    addTearDown(AnalytikaApp.stop);
    await tester.pumpWidget(_buttons());
    final took = await _timeTaps(tester: tester, count: 10000);

    // Act
    await startRecordingForTest();

    // Assert
    expect(recordedInteractions(), hasLength(AnalytikaLink.pendingLimit));
    expect(took, lessThan(const Duration(seconds: 90)));
    await stopRecordingForTest();
  });
}
