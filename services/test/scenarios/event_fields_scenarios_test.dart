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

const AnalytikaEventName _measured = AnalytikaEventName('measured');

RecordedEvent _single() => Analytika.events.named(_measured).value.single;

void main() {
  group('fields', () {
    testScenario(
      description: 'a NaN or infinite field is recorded as null, not as text',
      body: (tester) async {
        // Arrange
        const track = SampleTrack(_measured);

        // Act
        track(const <String, Object?>{
          'nan': double.nan,
          'infinite': double.infinity,
          'negative': double.negativeInfinity,
          'finite': 0.5,
        });

        // Assert
        expect(_single().fields, {'nan': null, 'infinite': null, 'negative': null, 'finite': 0.5});
      },
    );

    testScenario(
      description: 'a NaN inside a list or an object of a field is recorded as null',
      body: (tester) async {
        // Arrange
        const track = SampleTrack(_measured);

        // Act
        track(const <String, Object?>{
          'ratios': [1.5, double.nan],
          'nested': {'ratio': double.infinity},
        });

        // Assert
        expect(_single().fields, {
          'ratios': [1.5, null],
          'nested': {'ratio': null},
        });
      },
    );

    testScenario(
      description: 'a map changed after its event was sent leaves the event as sent',
      body: (tester) async {
        // Arrange
        final fields = <String, Object?>{'items': 1};

        // Act
        const SampleTrack(_measured)(fields);
        fields['items'] = 99;

        // Assert
        expect(_single().fields['items'], 1);
      },
    );

    testScenario(
      description: 'the fields of an event read back cannot be changed',
      body: (tester) async {
        // Arrange
        const SampleTrack(_measured)(const <String, Object?>{
          'items': 1,
          'tags': ['a'],
        });
        final read = _single();

        // Act
        void changeField() => read.fields['items'] = 2;
        void changeList() => (read.fields['tags']! as List<Object?>).add('b');

        // Assert
        expect(changeField, throwsUnsupportedError);
        expect(changeList, throwsUnsupportedError);
        expect(_single().fields, {
          'items': 1,
          'tags': ['a'],
        });
      },
    );
  });

  group('names and sizes', () {
    testScenario(
      description: 'a blank event name is refused as an empty one is',
      body: (tester) async {
        // Arrange
        const track = SampleTrack(AnalytikaEventName(' \t '));

        // Act
        void send() => track(const <String, Object?>{});

        // Assert
        expect(send, throwsAnalytika(AnalytikaErrorCode.emptyEventName));
      },
    );

    testScenario(
      description: 'an event name of the longest length is kept, one character more is refused',
      body: (tester) async {
        // Arrange
        final longest = AnalytikaEventName('n' * AnalytikaTrack.maxNameLength);
        final tooLong = AnalytikaEventName('n' * (AnalytikaTrack.maxNameLength + 1));

        // Act
        SampleTrack(longest)(const <String, Object?>{});
        void sendTooLong() => SampleTrack(tooLong)(const <String, Object?>{});

        // Assert
        expect(sendTooLong, throwsAnalytika(AnalytikaErrorCode.eventTooLarge));
        expect(Analytika.events.named(longest).count.value, 1);
      },
    );

    testScenario(
      description: 'fields over the size limit are refused, and nothing is written',
      body: (tester) async {
        // Arrange
        final fields = <String, Object?>{'text': 'x' * AnalytikaTrack.maxFieldsBytes};

        // Act
        void send() => const SampleTrack(_measured)(fields);

        // Assert
        expect(send, throwsAnalytika(AnalytikaErrorCode.eventTooLarge));
        expect(Analytika.events.named(_measured).count.value, 0);
      },
    );

    testScenario(
      description: 'fields just under the size limit are kept',
      body: (tester) async {
        // Arrange
        final fields = <String, Object?>{'text': 'x' * (AnalytikaTrack.maxFieldsBytes - 20)};

        // Act
        const SampleTrack(_measured)(fields);

        // Assert
        expect(Analytika.events.named(_measured).count.value, 1);
      },
    );
  });
}
