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

import 'dart:collection';
import 'dart:convert';

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_services_analytika/src/error/analytika_exception.dart';
import 'package:meta/meta.dart';

/// The checks and the copy of the name and the fields of an event, before
/// it is recorded or kept until `Analytika.initialize()`.
@internal
final class EventFields {
  /// The longest name of an event, in characters.
  static const int maxNameLength = 128;

  /// The most bytes the fields of an event take as UTF-8 JSON.
  static const int maxBytes = 8 * 1024;

  const EventFields._();

  /// [fields] as they are recorded for the event [name] of type [type]:
  /// an unmodifiable copy at every depth, with a NaN or infinite number
  /// as `null`, or `null` when the fields hold themselves, which JSON
  /// cannot write. Throws an [AnalytikaException] when [name] is blank or
  /// longer than [maxNameLength], or when the fields take more than
  /// [maxBytes].
  static Map<String, Object?>? checked({
    required AnalytikaEventName name,
    required Map<String, Object?> fields,
    required Type type,
  }) {
    if (name.value.trim().isEmpty) {
      throw AnalytikaException.emptyEventName(type);
    }
    if (name.value.length > maxNameLength) {
      throw AnalytikaException.eventTooLarge(
        event: type,
        problem: 'its name has ${name.value.length} characters, $maxNameLength at most',
      );
    }
    final Map<String, Object?> copy;
    try {
      copy = _frozenObject(object: fields, inside: HashSet.identity());
    } on _HoldsItself {
      return null;
    }
    final bytes = utf8.encode(jsonEncode(copy, toEncodable: encodable)).length;
    if (bytes > maxBytes) {
      throw AnalytikaException.eventTooLarge(
        event: type,
        problem: 'its fields take $bytes bytes of JSON, $maxBytes at most',
      );
    }
    return copy;
  }

  /// An unmodifiable copy of [object] at every depth, as it is read back.
  static Map<String, Object?> frozenObject(Map<String, Object?> object) =>
      _frozenObject(object: object, inside: HashSet.identity());

  /// An unmodifiable copy of [object], its values copied as [_frozen]
  /// does, [inside] holding the maps and lists it is inside of.
  static Map<String, Object?> _frozenObject({required Map<String, Object?> object, required Set<Object> inside}) {
    if (!inside.add(object)) throw const _HoldsItself();
    final copy = Map<String, Object?>.unmodifiable({
      for (final MapEntry(:key, :value) in object.entries) key: _frozen(value, inside: inside),
    });
    inside.remove(object);
    return copy;
  }

  /// [value] as it is recorded: a map or a list as an unmodifiable copy at
  /// every depth, a NaN or infinite number as `null`, and any other value
  /// as it is; throws a [_HoldsItself] when it is inside itself.
  static Object? _frozen(Object? value, {required Set<Object> inside}) {
    switch (value) {
      case final double number when !number.isFinite:
        return null;
      case final Map<String, Object?> object:
        return _frozenObject(object: object, inside: inside);
      case final Iterable<Object?> values:
        if (!inside.add(values)) throw const _HoldsItself();
        final copy = List<Object?>.unmodifiable(values.map((item) => _frozen(item, inside: inside)).toList());
        inside.remove(values);
        return copy;
      case _:
        return value;
    }
  }
}

/// A map or a list found inside itself, which JSON cannot write.
final class _HoldsItself implements Exception {
  const _HoldsItself();
}
