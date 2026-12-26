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

import 'package:fiber_analytika/gen/database/tables.g.dart';
import 'package:meta/meta.dart';
import 'package:sqlite3/common.dart';

/// The reads and writes of one family of the tables of the analytics.
///
/// A write at the pace of the fingers that the typed tables make slower,
/// or that no typed update says, is made with [prepare]: prepared at its
/// first use on the tables of [tables], and released by [dispose]. Every
/// other access goes through the typed tables, so a DAO adds no work to
/// a write beyond the call itself.
abstract base class AnalytikaDao {
  /// The typed tables of the analytics.
  @protected
  final AnalytikaTables tables;
  final List<CommonPreparedStatement> _statements = [];

  /// A DAO of [tables].
  AnalytikaDao(this.tables);

  /// The statement of [sql], released by [dispose].
  @protected
  CommonPreparedStatement prepare(String sql) {
    final statement = tables.database.prepare(sql);
    _statements.add(statement);
    return statement;
  }

  /// Releases the statements of this DAO, leaving the tables set up.
  void dispose() {
    for (final statement in _statements) {
      statement.close();
    }
    _statements.clear();
  }
}
