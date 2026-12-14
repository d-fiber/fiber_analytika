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

import 'dart:convert';

import 'package:fiber_analytika/src/model/json_read.dart';
import 'package:fiber_database/fiber_database.dart';

/// Keeps a value as the JSON text of an object, for the columns that hold
/// a setup, a description or the fields of an event.
///
/// A subclass only says how its value becomes a JSON object and back:
///
/// ```dart
/// final class RunAppColumn extends JsonColumn<RunApp> {
///   const RunAppColumn();
///
///   @override
///   Map<String, Object?> encode(RunApp value) => value.toJson();
///
///   @override
///   RunApp decode(Map<String, Object?> json) => RunApp.fromJson(json);
/// }
/// ```
abstract base class JsonColumn<D extends Object> extends ColumnConverter<D, String> {
  /// A converter of JSON objects.
  const JsonColumn();

  /// [value] as a JSON object.
  Map<String, Object?> encode(D value);

  /// The value [json] holds.
  D decode(Map<String, Object?> json);

  @override
  String toSql(D value) => jsonEncode(encode(value), toEncodable: encodable);

  @override
  D fromSql(String value) => decode(decodeObject(value));
}
