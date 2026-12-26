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

import 'package:fiber_analytika/recording.dart';
import 'package:flutter_test/flutter_test.dart';

InteractionDraft _search(int length) => InteractionDraft(kind: InteractionKind.search, amount: length);

List<int?> _amounts(List<InteractionDraft> captures) => captures.map((capture) => capture.amount).toList();

void main() {
  test('drain gives the captures in their order and empties the buffer', () {
    // Arrange
    final pending = PendingCaptures<InteractionDraft>(3)
      ..add(_search(1))
      ..add(_search(2));

    // Act
    final drained = pending.drain();

    // Assert
    expect(_amounts(drained), [1, 2]);
    expect(pending.drain(), isEmpty);
  });

  test('the oldest capture is dropped past the limit', () {
    // Arrange
    final pending = PendingCaptures<InteractionDraft>(3);

    // Act
    for (var i = 1; i <= 5; i++) {
      pending.add(_search(i));
    }

    // Assert
    expect(_amounts(pending.drain()), [3, 4, 5]);
  });

  test('clear drops every capture', () {
    // Arrange
    final pending = PendingCaptures<InteractionDraft>(2)..add(_search(1));

    // Act
    pending.clear();

    // Assert
    expect(pending.drain(), isEmpty);
  });

  test('random adds and drains always give the last captures in order', () {
    // Arrange
    final random = Random(162);
    final mismatches = <String>[];

    // Act
    for (var round = 0; round < 2000; round++) {
      final limit = 1 + random.nextInt(20);
      final pending = PendingCaptures<int>(limit);
      final added = <int>[];
      final steps = random.nextInt(80);
      for (var step = 0; step < steps; step++) {
        if (random.nextInt(10) == 0) {
          final expected = added.length > limit ? added.sublist(added.length - limit) : [...added];
          final drained = pending.drain();
          if (drained.join(',') != expected.join(',')) mismatches.add('round $round: $drained, not $expected');
          added.clear();
        } else {
          pending.add(step);
          added.add(step);
        }
      }
    }

    // Assert
    expect(mismatches, isEmpty);
  });
}
