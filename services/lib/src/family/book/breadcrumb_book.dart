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
import 'package:fiber_services_analytika/src/error/analytika_exception.dart';
import 'package:fiber_services_analytika/src/model/breadcrumb/analytika_breadcrumbs.dart';
import 'package:fiber_services_analytika/src/read/analytika_observable.dart';
import 'package:fiber_services_analytika/src/read/read_equality.dart';
import 'package:meta/meta.dart';

/// The breadcrumbs of the last moments, reached through
/// `Analytika.breadcrumbs`: the last screens with their times and the last
/// taps with their targets, to tell what led to an error.
///
/// ```dart
/// final trail = Analytika.breadcrumbs.latest(10).value;
/// Logan.error(message: 'Payment failed.', data: {'trail': trail.toJson()});
/// ```
///
/// They hold names and times only: never a position,
/// a text, or what a screen showed.
final class BreadcrumbBook {
  /// How many screens and taps the breadcrumbs attached to an error log
  /// hold.
  static const int defaultCount = 10;

  /// The breadcrumbs of `Analytika.breadcrumbs`, which is how an app
  /// reaches them.
  @internal
  const BreadcrumbBook.internal();

  /// The last [count] screens visited and the last [count] taps, the
  /// oldest first, across sessions and runs.
  ///
  /// Its reads throw an `AnalytikaException` of code `invalidQuery` when
  /// [count] is negative.
  AnalytikaObservable<AnalytikaBreadcrumbs> latest([int count = defaultCount]) => AnalytikaObservable.query(
    check: () {
      if (count < 0) {
        throw AnalytikaException.invalidQuery('the count is $count: give 0 or more.');
      }
    },
    read: (queries) => queries.replays.breadcrumbs(count),
    same: ReadEqualities.values(),
    tables: const [AnalytikaTable.visits, AnalytikaTable.interactions],
  );
}
