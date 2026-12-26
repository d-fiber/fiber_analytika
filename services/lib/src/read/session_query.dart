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

import 'package:fiber_parity/fiber_parity.dart';
import 'package:fiber_services_analytika/src/error/analytika_exception.dart';
import 'package:flutter/foundation.dart';

/// Which sessions a read or a share takes, the latest started first: the
/// ones started from [from], included, to [to], excluded, up to [limit].
///
/// ```dart
/// final json = Analytika.share.toJson(const SessionQuery(limit: 3));
/// ```
///
/// A time names an instant: a local [DateTime] and a UTC one of the same
/// instant take the same sessions.
@immutable
final class SessionQuery with Parity {
  /// The earliest start of a session taken, included, any when `null`.
  final DateTime? from;

  /// The start before which a session is taken, excluded, any when `null`.
  final DateTime? to;

  /// How many sessions are taken at most, the latest first, all of them
  /// when `null`.
  final int? limit;

  /// A query of the sessions started from [from] to [to], up to [limit],
  /// every session kept when each is left out.
  const SessionQuery({this.from, this.to, this.limit});

  /// Throws an [AnalytikaException] of code `invalidQuery` when [limit] is
  /// negative or [to] is before [from].
  @internal
  void check() {
    final limit = this.limit;
    if (limit != null && limit < 0) {
      throw AnalytikaException.invalidQuery('the limit is $limit: give 0 or more, or nothing for every session.');
    }
    final from = this.from;
    final to = this.to;
    if (from != null && to != null && to.isBefore(from)) {
      throw AnalytikaException.invalidQuery('the end $to is before the start $from.');
    }
  }

  @override
  void props(ParityProps props) => props
    ..value(name: 'from', value: from)
    ..value(name: 'to', value: to)
    ..value(name: 'limit', value: limit);
}
