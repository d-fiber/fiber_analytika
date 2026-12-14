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

import 'package:fiber_observable/fiber_observable.dart';
import 'package:meta/meta.dart';

/// A model of the analytics turned into its JSON, which [ReadEqualities]
/// compares.
@internal
typedef ToJson<T> = Map<String, Object?> Function(T model);

/// The [ObservableEquality]s of the reads of Analytika.
@internal
// The reads of every family share these functions.
// ignore: avoid_classes_with_only_static_members
abstract final class ReadEqualities {
  /// Compares with `==`, for values and models that define it.
  static ObservableEquality<T> values<T>() =>
      (previous, next) => previous == next;

  /// Compares two lists of models by the JSON [toJson] gives of each.
  static ObservableEquality<List<T>> listsBy<T>(ToJson<T> toJson) => (previous, next) {
    if (identical(previous, next)) return true;
    if (previous.length != next.length) return false;
    for (var i = 0; i < previous.length; i++) {
      if (!jsonEquals(a: toJson(previous[i]), b: toJson(next[i]))) {
        return false;
      }
    }
    return true;
  };

  /// Compares two models, each `null` or not, by the JSON [toJson] gives.
  static ObservableEquality<T?> nullableBy<T extends Object>(ToJson<T> toJson) => (previous, next) {
    if (previous == null || next == null) return previous == next;
    return jsonEquals(a: toJson(previous), b: toJson(next));
  };

  /// Whether [a] and [b] hold the same JSON: the same maps, lists and
  /// values, at every depth.
  static bool jsonEquals({required Object? a, required Object? b}) {
    if (a is Map<String, Object?> && b is Map<String, Object?>) {
      if (a.length != b.length) return false;
      for (final entry in a.entries) {
        if (!b.containsKey(entry.key) || !jsonEquals(a: entry.value, b: b[entry.key])) {
          return false;
        }
      }
      return true;
    }
    if (a is List<Object?> && b is List<Object?>) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (!jsonEquals(a: a[i], b: b[i])) return false;
      }
      return true;
    }
    return a == b;
  }
}
