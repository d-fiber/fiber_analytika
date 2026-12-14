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
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:fiber_services_analytika/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/sample_events.dart';

final class _KeptSender implements AnalytikaSender {
  final List<String> sent = [];

  @override
  Future<void> send(String export) async => sent.add(export);
}

Future<void> _initialize([AnalytikaSender? sender]) => startAnalytikaForTest(sender: sender);

/// Opens a database in memory that outlives `Analytika.dispose()`, so that
/// what a first launch kept is read by the next one.
Future<AnalytikaTables> _launchedBefore() async {
  final tables = await AnalytikaTables.open(database: sqlite3.openInMemory());
  await _initialize();
  await Analytika.dispose();
  return tables;
}

List<AnalytikaInteraction> _interactions() => Analytika.interactions.ofSession(Analytika.sessions.currentId!).value;

void main() {
  testWidgets('an event tracked before the database opens is written', (tester) async {
    // Arrange
    final tables = await _launchedBefore();
    Analytika.events.track(const ProductAdded());

    // Act
    await _initialize();

    // Assert
    final events = Analytika.events.ofSession(Analytika.sessions.currentId!).value;
    expect(events.single.name, ProductAdded.eventName);
    await Analytika.dispose();
    tables.close();
  });

  testWidgets('at most pendingLimit captures wait for the database', (tester) async {
    // Arrange
    final tables = await _launchedBefore();
    for (var i = 0; i < Analytika.pendingLimit + 10; i++) {
      Analytika.interactions.searched(queryLength: i, resultCount: 0);
    }

    // Act
    await _initialize();

    // Assert
    final searches = _interactions().whereType<SearchInteraction>().toList();
    expect(searches, hasLength(Analytika.pendingLimit));
    expect(searches.first.queryLength, 10);
    await Analytika.dispose();
    tables.close();
  });

  testWidgets('dispose drops what was captured and not written', (tester) async {
    // Arrange
    final tables = await _launchedBefore();
    Analytika.interactions.searched(queryLength: 3, resultCount: 1);

    // Act
    await Analytika.dispose();
    await _initialize();

    // Assert
    expect(_interactions(), isEmpty);
    await Analytika.dispose();
    tables.close();
  });

  testWidgets('send gives the export to the sender', (tester) async {
    // Arrange
    final sender = _KeptSender();
    await startAnalytikaForTest(sender: sender, database: sqlite3.openInMemory());

    // Act
    final result = await Analytika.share.send();

    // Assert
    expect(result, AnalytikaSendResult.sent);
    expect(sender.sent.single, contains('"sessions"'));
    await Analytika.dispose();
  });

  testWidgets('send says why it sends nothing', (tester) async {
    // Arrange
    final before = await Analytika.share.send();
    await startAnalytikaForTest(database: sqlite3.openInMemory());

    // Act
    final withoutSender = await Analytika.share.send();

    // Assert
    expect(before, AnalytikaSendResult.notInitialized);
    expect(withoutSender, AnalytikaSendResult.noSender);
    await Analytika.dispose();
  });
}
