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
import 'package:fiber_services_analytika/src/family/book/session_book.dart';
import 'package:fiber_services_analytika/src/model/analytika_session.dart';
import 'package:fiber_services_analytika/src/read/analytika_observable.dart';
import 'package:fiber_services_analytika/src/read/read_equality.dart';
import 'package:meta/meta.dart';

/// What a service reads of the sessions Analytika records on its own,
/// through `analytika.session`: the session now, and how many sessions
/// started since the first launch.
///
/// ```dart
/// final isFifthSession = analytika.session.count.value == 5;
/// final source = analytika.session.current.value?.entrySource;
/// ```
///
/// The screens, the taps and the reports describe the app, and stay on
/// `Analytika`. Each read throws an `AnalytikaException` before
/// `Analytika.initialize()`, from its `value`, and as an error of its
/// `stream`.
@immutable
final class AnalytikaSessionReads {
  /// The reads of `analytika.session`, which is how a service reaches them.
  @internal
  const AnalytikaSessionReads.internal();

  /// The session being recorded, `null` before it starts.
  AnalytikaObservable<AnalytikaSession?> get current => const SessionBook.internal().current;

  /// How many sessions started since the first launch, this one included:
  /// it is kept when the retention deletes the old sessions, so it can
  /// gate a product rule, such as asking for a rating in the fifth one.
  AnalytikaObservable<int> get count => AnalytikaObservable.query(
    read: (queries) => queries.sessions.started(),
    same: ReadEqualities.values(),
    tables: const [AnalytikaTable.sessions, AnalytikaTable.settings],
  );
}
