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
  final start = DateTime.utc(2026, 11, 30, 9);

  test('a session takes replay steps up to its limit', () {
    // Arrange
    final session = LiveSession(id: const SessionId(1), startedAt: start, isLaunch: false, isForeground: true);
    for (var step = 0; step < LiveSession.replayLimit; step++) {
      session.takeReplayStep();
    }

    // Act
    final isTaken = session.takeReplayStep();

    // Assert
    expect(isTaken, isFalse);
    expect(session.isLaunch, isFalse);
    expect(session.startedAt, start);
  });

  test('a back and forth between two screens is a ping-pong', () {
    // Arrange
    final session = LiveSession(id: const SessionId(1), startedAt: start, isLaunch: true, isForeground: true);
    const list = ScreenName('/list');
    const detail = ScreenName('/detail');

    // Act
    final steps = [
      for (final screen in [list, detail, list, detail, const ScreenName('/cart')]) session.visitClosesPingPong(screen),
    ];

    // Assert
    expect(steps, [false, false, false, true, false]);
  });

  test('the active clock counts only while it runs', () {
    // Arrange
    var now = start;
    final elapsed = withClock(Clock(() => now), () {
      final active = ActiveClock(false);
      now = now.add(const Duration(seconds: 5));
      active.resume();
      now = now.add(const Duration(seconds: 3));
      active.pause();
      now = now.add(const Duration(seconds: 7));
      active
        ..pause()
        ..resume();
      now = now.add(const Duration(seconds: 2));

      // Act
      return active.elapsed;
    });

    // Assert
    expect(elapsed, const Duration(seconds: 5));
  });

  test('the active clock ignores a clock that goes back', () {
    // Arrange
    var now = start;
    final elapsed = withClock(Clock(() => now), () {
      final active = ActiveClock(true);
      now = now.subtract(const Duration(seconds: 4));

      // Act
      return active.elapsed;
    });

    // Assert
    expect(elapsed, Duration.zero);
  });

  test('the monotonic clock never goes back', () {
    // Arrange
    var now = start;
    final times = withClock(Clock(() => now), () {
      final monotonic = MonotonicClock();
      final first = monotonic.now();
      now = now.subtract(const Duration(seconds: 10));
      final second = monotonic.now();
      now = now.add(const Duration(seconds: 1));

      // Act
      return [first, second, monotonic.now()];
    });

    // Assert
    expect(times, [start, start, start.add(const Duration(seconds: 1))]);
  });
}
