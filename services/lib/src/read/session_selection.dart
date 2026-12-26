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
import 'package:fiber_services_analytika/src/family/write_analytika.dart';
import 'package:fiber_services_analytika/src/model/analytika_session.dart';
import 'package:fiber_services_analytika/src/read/analytika_observable.dart';
import 'package:fiber_services_analytika/src/read/read_equality.dart';
import 'package:fiber_services_analytika/src/read/session_query.dart';
import 'package:meta/meta.dart';

/// The sessions started before a time, or every session, as a read the
/// latest first, which [delete] deletes.
///
/// ```dart
/// final kept = Analytika.sessions.all.value;
/// Analytika.sessions.before(DateTime.now().subtract(const Duration(days: 7))).delete();
/// ```
final class SessionSelection extends AnalytikaObservable<List<AnalytikaSession>> {
  static final ObservableEquality<List<AnalytikaSession>> _sameSessions = ReadEqualities.listsBy(
    (session) => session.toJson(),
  );

  /// The start before which a session is taken, excluded, every session
  /// when `null`.
  final DateTime? before;

  /// The sessions started before [before], every session when it is
  /// `null`.
  @internal
  SessionSelection.internal({this.before})
    : super.query(
        read: (queries) => queries.sessions.where(SessionQuery(to: before)),
        same: _sameSessions,
        tables: const [AnalytikaTable.sessions],
      );

  /// Deletes the sessions of the selection but the current one, with their
  /// screens, interactions, events and uses of the features, and the runs
  /// started before [before] but the current one, with their changes, and
  /// returns how many sessions it deleted. With [before], the days of use
  /// before its day go too; a session started exactly at [before] is kept.
  ///
  /// The count of sessions, the first launch and the retention are kept.
  /// The current session stays, so what is recorded next goes on in it.
  ///
  /// Throws an `AnalytikaException` before `Analytika.initialize()`, and of
  /// code `unavailable` when the sessions cannot be deleted.
  int delete() => writeAnalytika(
    write: (recorder) => recorder.store.sessions
        .except(keep: recorder.sessionId, keepRun: recorder.runs.runId, before: before)
        .delete()
        .sessions,
    action: 'be cleared',
  );
}
