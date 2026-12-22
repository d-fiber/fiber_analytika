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

import 'package:fiber_database/fiber_database.dart';
import 'package:sqlite3/common.dart';

/// Brings the analytics to the version 3 of their module, which keeps
/// nothing dated beyond the retention.
///
/// The version 2 kept the first time of each event and the uses of each
/// feature for the life of the app. The first times are now read from the
/// events kept, and the uses are kept by session in
/// `analytika_feature_uses`, which the purge of the sessions deletes: the
/// two tables of the version 2 are dropped with their rows, as they hold
/// uses older than the retention that no session refers to.
///
/// Never remove it: a device that still runs the version 2 runs it on its
/// way to the last version.
@MigrationStep(3)
void deleteDatedAggregates(CommonDatabase database) => database
  ..execute(
    'CREATE TABLE "analytika_feature_uses" ("session_id" INTEGER NOT NULL '
    'REFERENCES "analytika_sessions" ("id") ON DELETE CASCADE, "kind" TEXT NOT NULL, '
    '"name" TEXT NOT NULL, "uses" INTEGER NOT NULL, "first_at" INTEGER NOT NULL, '
    '"last_at" INTEGER NOT NULL, PRIMARY KEY ("session_id", "kind", "name")) STRICT, WITHOUT ROWID',
  )
  ..execute('DROP TABLE IF EXISTS "analytika_event_firsts"')
  ..execute('DROP TABLE IF EXISTS "analytika_features"');
