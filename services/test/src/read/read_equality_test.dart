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

import 'package:fiber_services_analytika/src/read/read_equality.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json(int value) => {'value': value};

void main() {
  test('two lists are equal when their items write the same JSON', () {
    // Arrange
    final equality = ReadEqualities.listsBy<int>(_json);
    final list = [1, 2];

    // Act
    final isSame = equality([1, 2], [1, 2]);

    // Assert
    expect(isSame, isTrue);
    expect(equality(list, list), isTrue);
    expect(equality([1], [1, 2]), isFalse);
    expect(equality([1, 2], [1, 3]), isFalse);
  });

  test('two optional values are equal when both are missing or write the same JSON', () {
    // Arrange
    final equality = ReadEqualities.nullableBy<int>(_json);

    // Act
    final isSame = equality(1, 1);

    // Assert
    expect(isSame, isTrue);
    expect(equality(null, null), isTrue);
    expect(equality(1, null), isFalse);
    expect(equality(1, 2), isFalse);
  });

  test('two JSON values are compared deeply', () {
    // Act
    final isSame = ReadEqualities.jsonEquals(
      a: {
        'list': [1, 2],
      },
      b: {
        'list': [1, 2],
      },
    );

    // Assert
    expect(isSame, isTrue);
    expect(ReadEqualities.jsonEquals(a: {'a': 1}, b: {'a': 1, 'b': 2}), isFalse);
    expect(ReadEqualities.jsonEquals(a: {'a': 1}, b: {'b': 1}), isFalse);
    expect(ReadEqualities.jsonEquals(a: [1], b: [1, 2]), isFalse);
    expect(ReadEqualities.jsonEquals(a: [1], b: [2]), isFalse);
    expect(ReadEqualities.values<int>()(1, 1), isTrue);
  });
}
