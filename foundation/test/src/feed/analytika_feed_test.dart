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
import 'package:flutter_test/flutter_test.dart';

final class _Listener implements FeedListener {
  final List<AnalytikaTableSet> changes = [];
  bool isClosed = false;

  @override
  void changed(AnalytikaTableSet changed) => changes.add(changed);

  @override
  void close() => isClosed = true;
}

void main() {
  test('the changes of one turn reach a listener at once', () async {
    // Arrange
    final feed = AnalytikaFeed();
    final listener = _Listener();
    feed.add(listener);

    // Act
    feed
      ..changed(AnalytikaTable.visits)
      ..changed(AnalytikaTable.paths);
    await Future<void>.delayed(Duration.zero);

    // Assert
    final changed = listener.changes.single;
    expect(changed.overlaps(AnalytikaTableSet.of([AnalytikaTable.paths])), isTrue);
    expect(changed.overlaps(AnalytikaTableSet.of([AnalytikaTable.events])), isFalse);
  });

  test('every table changes at once', () async {
    // Arrange
    final feed = AnalytikaFeed();
    final listener = _Listener();
    feed.add(listener);

    // Act
    feed.changedAll();
    await Future<void>.delayed(Duration.zero);

    // Assert
    expect(listener.changes.single, AnalytikaTableSet.of(AnalytikaTable.values));
  });

  test('a feed with no listener keeps nothing, and a removed listener hears nothing', () async {
    // Arrange
    final feed = AnalytikaFeed();
    final listener = _Listener();
    feed.changed(AnalytikaTable.runs);
    feed
      ..add(listener)
      ..remove(listener);

    // Act
    feed.changed(AnalytikaTable.runs);
    await Future<void>.delayed(Duration.zero);

    // Assert
    expect(listener.changes, isEmpty);
    expect(AnalytikaTableSet.none.isEmpty, isTrue);
  });

  test('a closed feed closes its listeners and drops what was pending', () async {
    // Arrange
    final feed = AnalytikaFeed();
    final listener = _Listener();
    feed
      ..add(listener)
      ..changed(AnalytikaTable.sessions);

    // Act
    feed.close();
    feed.changed(AnalytikaTable.sessions);
    await Future<void>.delayed(Duration.zero);

    // Assert
    expect(feed.isClosed, isTrue);
    expect(listener.isClosed, isTrue);
    expect(listener.changes, isEmpty);
  });
}
