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
import 'package:fiber_analytika/src/stored/analytika_setting.dart';
import 'package:fiber_analytika/src/tables/setting_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// The text kept under one setting, `null` while nothing is.
///
/// What the text means is up to the caller. Building it runs nothing: each
/// operation runs its query again.
///
/// ```dart
/// final count = daos.settings.key(AnalytikaSetting.sessionCount);
/// count.save('3');
/// count.get(); // '3'
/// ```
final class SettingAtKey extends KeySelection<String> {
  final AnalytikaTables _tables;
  final AnalytikaSetting _key;

  /// The setting `key` of `tables`.
  const SettingAtKey({required this._tables, required this._key});

  KeyQuery<SettingRow, String, SettingRowWhere, SettingRowUpdates> get _row => _tables.settings.key(_key.name);

  @override
  String? get() => _row.get()?.value;

  @override
  String require() => _row.require().value;

  @override
  Stream<String?> stream() => _row.stream().map((row) => row?.value);

  @override
  int count() => _row.count();

  @override
  bool exists() => _row.exists();

  @override
  void delete() => _row.delete().orThrow();

  /// Keeps [value] under this setting, replacing the value kept before.
  void save(String value) => _tables.settings.save(SettingRow(key: _key.name, value: value)).orThrow();

  /// Keeps [value] under this setting unless a value is kept there already,
  /// and returns whether it was written.
  ///
  /// The first launch and the first version are kept this way: the value
  /// written first stays.
  bool insert(String value) => _tables.settings.insert(SettingRow(key: _key.name, value: value)) is Written<SettingRow>;
}
