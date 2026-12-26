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
import 'package:fiber_parity/fiber_parity.dart';
import 'package:fiber_services_analytika/src/error/analytika_exception.dart';
import 'package:flutter/foundation.dart';

/// Which journeys `Analytika.reports.journeys` gives: the sequences of
/// [length] screens in a row, starting at [from] when it is given, the
/// most frequent first, up to [limit].
///
/// ```dart
/// final journeys = Analytika.reports.journeys(
///   const JourneyQuery(length: 3, from: ScreenName('/'), limit: 10),
/// );
/// ```
@immutable
final class JourneyQuery with Parity {
  /// How many screens a journey holds when [length] is left out.
  static const int defaultLength = 3;

  /// How many journeys are given when [limit] is left out.
  static const int defaultLimit = 20;

  /// The longest journey a query can ask for, so that a read stays cheap.
  static const int maxLength = 10;

  /// How many screens each journey holds, from 1 to [maxLength].
  final int length;

  /// The screen every journey starts at, any screen when `null`.
  final ScreenName? from;

  /// How many journeys are given at most, 0 or more.
  final int limit;

  /// A query of the journeys of [length] screens, from any screen or from
  /// [from], up to [limit].
  const JourneyQuery({this.length = defaultLength, this.from, this.limit = defaultLimit});

  /// Throws an [AnalytikaException] of code `invalidQuery` when [length]
  /// is outside 1 to [maxLength] or [limit] is negative.
  @internal
  void check() {
    if (length < 1 || length > maxLength) {
      throw AnalytikaException.invalidQuery('the length is $length: give 1 to $maxLength screens.');
    }
    if (limit < 0) {
      throw AnalytikaException.invalidQuery('the limit is $limit: give 0 or more.');
    }
  }

  @override
  void props(ParityProps props) => props
    ..value(name: 'length', value: length)
    ..value(name: 'from', value: from)
    ..value(name: 'limit', value: limit);
}
