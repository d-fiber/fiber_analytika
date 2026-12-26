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
import 'package:fiber_analytika/src/model/json_read.dart';
import 'package:fiber_analytika/src/stored/analytika_setting.dart';
import 'package:fiber_analytika/src/tables/setting_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// Every setting kept, read in one query, by its key.
///
/// The keys this version does not know, written by a later one, are left
/// out rather than misread.
///
/// ```dart
/// final settings = daos.settings.all.get();
/// settings[AnalytikaSetting.sessionCount]; // '3'
/// ```
final class SettingSelection extends Selection<String, Map<AnalytikaSetting, String>> {
  final AnalytikaTables _tables;

  /// The settings of `tables`.
  const SettingSelection(this._tables);

  @override
  Map<AnalytikaSetting, String> get() => _known(_tables.settings.all.get());

  @override
  Stream<Map<AnalytikaSetting, String>> stream() => _tables.settings.all.stream().map(_known);

  @override
  int count() => get().length;

  @override
  bool exists() => get().isNotEmpty;

  /// Deletes every setting, the ones a later version wrote too.
  @override
  void delete() => _tables.settings.all.delete().orThrow();

  static Map<AnalytikaSetting, String> _known(List<SettingRow> rows) => {
    for (final row in rows)
      if (enumNamed(values: AnalytikaSetting.values, name: row.key) case final AnalytikaSetting key) key: row.value,
  };
}
