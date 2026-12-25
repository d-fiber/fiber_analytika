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

/// The value of [values] named [name], `null` when [name] is `null` or
/// names none of them, so that a row written by a later version still
/// reads.
T? enumNamed<T extends Enum>({required List<T> values, required Object? name}) {
  if (name is! String) return null;
  for (final value in values) {
    if (value.name == name) return value;
  }
  return null;
}

/// [value] as an `int`, `null` when it is not a number.
int? intOf(Object? value) => value is num ? value.toInt() : null;

/// [value] as a `double`, `null` when it is not a number.
double? doubleOf(Object? value) => value is num ? value.toDouble() : null;

/// [value] as a `String`, `null` when it is not one.
String? stringOf(Object? value) => value is String ? value : null;

/// [value] as a `bool`, `null` when it is not one.
bool? boolOf(Object? value) => value is bool ? value : null;

/// [value] as a JSON object, empty when it is not one.
Map<String, Object?> objectOf(Object? value) => value is Map<String, Object?> ? value : const <String, Object?>{};

/// [json] without its `null` values, so that an export keeps only what
/// was known.
Map<String, Object?> withoutNulls(Map<String, Object?> json) => json..removeWhere((key, value) => value == null);

/// The time [microseconds] since the epoch, in UTC.
DateTime timeOf(Object? microseconds) => DateTime.fromMicrosecondsSinceEpoch(microseconds! as int, isUtc: true);

/// The time [microseconds] since the epoch, in UTC, `null` when it is
/// `null`.
DateTime? timeOrNull(Object? microseconds) => microseconds == null ? null : timeOf(microseconds);

/// The duration of [milliseconds], `null` when it is `null`.
Duration? millisecondsOrNull(Object? milliseconds) => milliseconds is int ? Duration(milliseconds: milliseconds) : null;

/// The duration of [microseconds], `null` when it is not a whole number.
Duration? microsecondsOrNull(Object? microseconds) => microseconds is int ? Duration(microseconds: microseconds) : null;

/// The duration of an average of [milliseconds], kept to the microsecond,
/// `null` when the average had no row to read, as `AVG` gives on no rows.
Duration? averageMillisecondsOrNull(Object? milliseconds) => switch (milliseconds) {
  final num value => Duration(microseconds: (value * 1000).round()),
  _ => null,
};

/// The JSON object a text column holds, empty when it holds another
/// value or a text that is not JSON, so that one damaged row does not stop
/// every read that meets it.
Map<String, Object?> decodeObject(Object? json) {
  try {
    return objectOf(jsonDecode(json! as String));
  } on FormatException {
    return const <String, Object?>{};
  }
}

/// [value] made encodable by `jsonEncode`: an enum by its name, a time in
/// ISO 8601, a duration in microseconds, and anything else by its text.
Object? encodable(Object? value) => switch (value) {
  final DateTime time => time.toUtc().toIso8601String(),
  final Duration duration => duration.inMicroseconds,
  final Enum value => value.name,
  final Iterable<Object?> values => values.toList(),
  _ => value.toString(),
};

/// [value] as a list of texts, its other items left out, empty when it is
/// not a list.
List<String> stringsOf(Object? value) => [
  if (value is List<Object?>)
    for (final item in value)
      if (item is String) item,
];
