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
import 'package:fiber_analytika/gen/database/schema.g.dart';
import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_database/schema_history.dart';
import 'package:fiber_database/testing.dart';
import 'package:flutter_test/flutter_test.dart';

/// The module as the version 1 shipped it, which kept the consent in its
/// settings.
final class _FirstVersion extends DatabaseModule {
  const _FirstVersion();

  @override
  ModuleName get name => AnalytikaTables.module.name;

  @override
  List<DatabaseMigration> get migrations => [
    for (final published in databaseHistory.versions.take(1))
      if (published.step case SqlSchemaStep(:final statements)) DatabaseMigration.sql(statements),
  ];
}

void main() {
  test('a database of the version 1 loses its consent and keeps its other '
      'settings', () async {
    // Arrange
    final lease = await Database.open(
      module: const _FirstVersion(),
      database: inMemoryDatabase(),
      keys: MemoryKeyStore(),
    );
    addTearDown(lease.release);
    lease.database
      ..execute('INSERT INTO "analytika_settings" ("key", "value") VALUES (?, ?)', ['consent', 'denied'])
      ..execute('INSERT INTO "analytika_settings" ("key", "value") VALUES (?, ?)', ['sessionCount', '4']);

    // Act
    final tables = AnalytikaTables();
    await tables.initialize(isInMemory: true);
    addTearDown(tables.dispose);
    final keys = tables.settings.all.get().map((row) => row.key).toList();

    // Assert
    expect(keys, ['sessionCount']);
    expect(SettingSelection(tables).get(), {AnalytikaSetting.sessionCount: '4'});
  });
}
