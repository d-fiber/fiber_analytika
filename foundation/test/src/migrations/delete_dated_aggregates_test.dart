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
import 'package:fiber_analytika/src/migrations/delete_consent.dart';
import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_database/schema_history.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/common.dart';

import '../../support/dao_harness.dart';

/// The module as the version 2 shipped it, which kept the first time of
/// each event and the uses of each feature for the life of the app.
final class _SecondVersion extends DatabaseModule {
  const _SecondVersion();

  @override
  ModuleName get name => AnalytikaTables.module.name;

  @override
  List<DatabaseMigration> get migrations => [
    for (final published in databaseHistory.versions.take(1))
      if (published.step case SqlSchemaStep(:final statements)) DatabaseMigration.sql(statements),
    const DatabaseMigration.code(deleteConsent),
  ];
}

List<String> _tableNames(CommonDatabase database) => [
  for (final row in database.select("SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name"))
    row['name'] as String,
];

void main() {
  test('a database of the version 2 drops its dated aggregates and keeps its settings and days', () async {
    // Arrange
    final lease = await ModuleDatabase.leaseInMemory(const _SecondVersion());
    addTearDown(lease.release);
    lease.database
      ..execute('INSERT INTO "analytika_settings" ("key", "value") VALUES (?, ?)', ['sessionCount', '4'])
      ..execute('INSERT INTO "analytika_days" ("day", "sessions", "launches") VALUES (?, ?, ?)', [20261130, 1, 1])
      ..execute('INSERT INTO "analytika_event_firsts" ("name", "at") VALUES (?, ?)', ['paid', 0]);

    // Act
    final tables = await AnalytikaTables.inMemory();
    addTearDown(tables.close);
    final daos = AnalytikaDaos(tables);

    // Assert
    final names = _tableNames(lease.database);
    expect(names, contains('analytika_feature_uses'));
    expect(names, isNot(contains('analytika_event_firsts')));
    expect(names, isNot(contains('analytika_features')));
    expect(daos.settings.values(), {AnalytikaSetting.sessionCount: '4'});
    expect(daos.settings.days().single.day, 20261130);
  });

  test('the uses of a feature are written to the table the version 3 creates', () async {
    // Arrange
    final lease = await ModuleDatabase.leaseInMemory(const _SecondVersion());
    addTearDown(lease.release);
    final tables = await AnalytikaTables.inMemory();
    addTearDown(tables.close);
    final daos = AnalytikaDaos(tables);
    final session = addSession(daos);

    // Act
    daos.insights.countFeature(kind: FeatureKind.key, name: const FeatureName('share'), at: day, sessionId: session);

    // Assert
    expect(daos.insights.features().single.uses, 1);
  });
}
