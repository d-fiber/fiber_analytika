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

import 'package:fiber_app_analytika/src/capture/tap/rage_tap_options.dart';
import 'package:fiber_app_analytika/src/capture/tap/tap_classifier.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const place = Offset(100, 100);

  test('a press held for the long press timeout is a long press', () {
    // Arrange
    const held = kLongPressTimeout;

    // Act
    final isLong = TapClassifier.isLongPress(held);

    // Assert
    expect(isLong, isTrue);
  });

  test('a second tap far from the first is not a double tap', () {
    // Arrange
    final classifier = TapClassifier(const RageTapOptions())..isDoubleTap(position: place, time: Duration.zero);

    // Act
    final isDouble = classifier.isDoubleTap(position: const Offset(400, 400), time: const Duration(milliseconds: 100));

    // Assert
    expect(isDouble, isFalse);
  });

  test('a third quick tap starts a new double tap', () {
    // Arrange
    final classifier = TapClassifier(const RageTapOptions())
      ..isDoubleTap(position: place, time: Duration.zero)
      ..isDoubleTap(position: place, time: const Duration(milliseconds: 100));

    // Act
    final isDouble = classifier.isDoubleTap(position: place, time: const Duration(milliseconds: 200));

    // Assert
    expect(isDouble, isFalse);
  });

  test('a burst is counted once, when it reaches its count', () {
    // Arrange
    final classifier = TapClassifier(const RageTapOptions(taps: 3));

    // Act
    final counts = [
      for (var i = 0; i < 5; i++)
        classifier.burst(
          position: place,
          time: Duration(milliseconds: 100 * i),
        ),
    ];

    // Assert
    expect(counts, [null, null, 3, null, null]);
  });

  test('a tap out of the radius starts a new burst', () {
    // Arrange
    final classifier = TapClassifier(const RageTapOptions(taps: 2))..burst(position: place, time: Duration.zero);

    // Act
    final count = classifier.burst(position: const Offset(300, 100), time: const Duration(milliseconds: 100));

    // Assert
    expect(count, isNull);
  });
}
