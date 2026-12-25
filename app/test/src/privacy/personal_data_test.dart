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

import 'dart:math';

import 'package:fiber_app_analytika/src/privacy/personal_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('redactPersonalData', () {
    const corpus = <String, String>{
      'jane.doe@example.com': '<redacted>',
      'Mail jane.doe%40example.com': 'Mail <redacted>',
      'jane.doe%2540example.com': '<redacted>',
      'Call +33 6 12 34 56 78': 'Call <redacted>',
      'Call (555) 123-4567 now': 'Call <redacted> now',
      'Order 12345678': 'Order <redacted>',
      'token 3f2504e0-4f89-11d3-9a0c-0305e82c3301': 'token <redacted>',
      'eyJhbGciOiJIUzI1NiJ9abc123': '<redacted>',
      'Pay': 'Pay',
      'Step 2 of 3': 'Step 2 of 3',
      'version 1.2.3': 'version 1.2.3',
      'checkout_screen_section': 'checkout_screen_section',
      'Save%20draft': 'Save draft',
      '100%': '100%',
      '%zz broken': '%zz broken',
      '%FF': '\uFFFD',
      'Café': 'Café',
      'مرحبا jane@example.com': 'مرحبا <redacted>',
      '': '',
    };

    for (final entry in corpus.entries) {
      test('reads "${entry.key}" as "${entry.value}"', () {
        // Arrange
        final text = entry.key;

        // Act
        final redacted = redactPersonalData(text);

        // Assert
        expect(redacted, entry.value);
      });
    }

    test('leaves no email address in random labels, encoded or not', () {
      // Arrange
      final random = Random(162);
      const alphabet = 'abcdefghijklmnopqrstuvwxyz ._-/';
      String word(int length) =>
          String.fromCharCodes([for (var i = 0; i < length; i++) alphabet.codeUnitAt(random.nextInt(alphabet.length))]);
      final leaks = <String>[];

      // Act
      for (var round = 0; round < 2000; round++) {
        final user = 'u${word(1 + random.nextInt(8)).replaceAll(RegExp(r'[\s/]'), '')}';
        final at = random.nextBool() ? '@' : (random.nextBool() ? '%40' : '%2540');
        final label = '${word(random.nextInt(6))} $user${at}mail.example ${word(random.nextInt(6))}';
        final redacted = redactPersonalData(label);
        if (redacted.contains('@') || redacted.contains('mail.example')) leaks.add('$label -> $redacted');
      }

      // Assert
      expect(leaks, isEmpty);
    });
  });

  group('redactRouteName', () {
    test('drops the query and the fragment of a route name', () {
      // Arrange
      const name = '/reset?token=abc#top';

      // Act
      final redacted = redactRouteName(name);

      // Assert
      expect(redacted, '/reset');
    });

    test('redacts an email address in a segment of the path', () {
      // Arrange
      const name = '/users/jane.doe@example.com/orders';

      // Act
      final redacted = redactRouteName(name);

      // Assert
      expect(redacted, '/users/<redacted>/orders');
    });

    test('keeps a short id and a route pattern', () {
      // Arrange
      const names = ['/store/42', '/store/:storeId'];

      // Act
      final redacted = [for (final name in names) redactRouteName(name)];

      // Assert
      expect(redacted, names);
    });
  });

  group('PersonalData', () {
    tearDown(() => PersonalData.isRedacting = true);

    test('keeps the labels as they are once the redaction is off', () {
      // Arrange
      PersonalData.isRedacting = false;

      // Act
      final label = PersonalData.label('jane@example.com');

      // Assert
      expect(label, 'jane@example.com');
      expect(PersonalData.isRecordable('jane@example.com'), isTrue);
      expect(PersonalData.screenName('/users/jane@example.com?x=1'), '/users/jane@example.com?x=1');
    });

    test('refuses a parameter holding an encoded email address', () {
      // Arrange
      const value = 'jane.doe%40example.com';

      // Act
      final isRecordable = PersonalData.isRecordable(value);

      // Assert
      expect(isRecordable, isFalse);
      expect(PersonalData.isRecordable('reviews'), isTrue);
      expect(PersonalData.isRecordable('Save%20draft'), isTrue);
    });

    test('gives the same label from its cache, past its limit too', () {
      // Arrange
      final labels = [for (var i = 0; i < 600; i++) 'label $i'];

      // Act
      final first = [for (final label in labels) PersonalData.label(label)];
      final again = [for (final label in labels) PersonalData.label(label)];

      // Assert
      expect(again, first);
      expect(PersonalData.label('jane@example.com'), '<redacted>');
    });
  });
}
