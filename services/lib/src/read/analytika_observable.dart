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
import 'package:fiber_observable/fiber_observable.dart';
import 'package:fiber_services_analytika/src/error/analytika_exception_of.dart';
import 'package:fiber_services_analytika/src/feed/feed_changes.dart';
import 'package:fiber_services_analytika/src/read/read_analytika.dart';
import 'package:fiber_services_analytika/src/store/queries/analytika_queries.dart';
import 'package:flutter/foundation.dart';

/// An observable of what the analytics keep in the database, such as
/// `Analytika.sessions.all`: its result now with [value], or as it changes
/// with [stream].
///
/// ```dart
/// final sessions = Analytika.sessions.all.value;
/// Analytika.sessions.count.stream.listen(showSessionCount);
/// ```
///
/// A read can be kept and read again: each [value] reads anew, and [stream]
/// can be listened to any number of times, each listener on its own.
///
/// A read throws an `AnalytikaException`, from [value] and as an error of
/// [stream]: of code `AnalytikaErrorCode.notInitialized` before
/// `Analytika.initialize()` and after `Analytika.dispose()`, `invalidQuery`
/// for a query it cannot run, and `unavailable` when the analytics cannot
/// be read.
///
/// The stream gives a new result only when it changed. A failed read
/// leaves the stream open. A listener that starts before
/// `Analytika.initialize()` gets the `notInitialized` error then the end of
/// the stream, and `Analytika.dispose()` ends the stream.
///
/// A time that grows while a session or a visit runs, such as its active
/// time, moves in the stream when something happens, not as the clock
/// runs: read [value] for the time now.
base class AnalytikaObservable<T> extends ComputedObservable<T> {
  /// A read of the database through [read], whose results [same] compares,
  /// which only a write to [tables] can change.
  @internal
  AnalytikaObservable.stored({
    required T Function() read,
    required ObservableEquality<T> same,
    required Iterable<AnalytikaTable> tables,
  }) : this._stored(read: read, same: same, tables: AnalytikaTableSet.of(tables));

  /// A read of the database through [read] on the queries of the
  /// analytics, whose results [same] compares, which only a write to
  /// [tables] can change, after [check] refused a query it cannot run.
  @internal
  AnalytikaObservable.query({
    required T Function(AnalytikaQueries queries) read,
    required ObservableEquality<T> same,
    required Iterable<AnalytikaTable> tables,
    VoidCallback? check,
  }) : this.stored(
         read: () {
           check?.call();
           return readAnalytika(read: read);
         },
         same: same,
         tables: tables,
       );

  AnalytikaObservable._stored({
    required T Function() read,
    required ObservableEquality<T> same,
    required AnalytikaTableSet tables,
  }) : super(read: () => _readAsAnalytika(read), changes: () => feedChanges(tables), same: same);

  static T _readAsAnalytika<T>(T Function() read) {
    try {
      return read();
    } on Object catch (failure, failureStack) {
      throwAsAnalytikaException(error: failure, stackTrace: failureStack, action: 'be read');
    }
  }
}
