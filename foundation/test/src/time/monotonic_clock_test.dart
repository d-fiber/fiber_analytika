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

import 'package:clock/clock.dart';
import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime wall;

  DateTime read(MonotonicClock time) => withClock(Clock(() => wall), time.now);

  setUp(() => wall = DateTime.utc(2026, 3, 1, 10));

  test('a step back of the clock within a day never makes the time go back', () {
    // Arrange
    final time = MonotonicClock();
    read(time);
    wall = DateTime.utc(2026, 3, 1, 9);

    // Act
    final now = read(time);

    // Assert
    expect(now, DateTime.utc(2026, 3, 1, 10));
  });

  test('the time after a small step back goes on from the latest one', () {
    // Arrange
    final time = MonotonicClock();
    read(time);
    wall = DateTime.utc(2026, 3, 1, 9);
    read(time);

    // Act
    wall = DateTime.utc(2026, 3, 1, 9, 5);

    // Assert
    expect(read(time), DateTime.utc(2026, 3, 1, 10, 5));
  });

  test('a step back of more than a day follows the clock again', () {
    // Arrange
    final time = MonotonicClock();
    wall = DateTime.utc(2099);
    read(time);

    // Act
    wall = DateTime.utc(2026, 3, 1, 10, 5);

    // Assert
    expect(read(time), DateTime.utc(2026, 3, 1, 10, 5));
  });

  test('after a correction, a small step back is absorbed again', () {
    // Arrange
    final time = MonotonicClock();
    wall = DateTime.utc(2099);
    read(time);
    wall = DateTime.utc(2026, 3, 1, 10);
    read(time);

    // Act
    wall = DateTime.utc(2026, 3, 1, 9, 30);

    // Assert
    expect(read(time), DateTime.utc(2026, 3, 1, 10));
  });

  test('a step back of exactly a day is still absorbed', () {
    // Arrange
    final time = MonotonicClock();
    read(time);

    // Act
    wall = wall.subtract(MonotonicClock.maxStepBack);

    // Assert
    expect(read(time), DateTime.utc(2026, 3, 1, 10));
  });
}
