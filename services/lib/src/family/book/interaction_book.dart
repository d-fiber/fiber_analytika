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
import 'package:fiber_services_analytika/src/analytika_state.dart';
import 'package:fiber_services_analytika/src/model/analytika_interaction.dart';
import 'package:fiber_services_analytika/src/read/analytika_observable.dart';
import 'package:fiber_services_analytika/src/read/read_equality.dart';
import 'package:meta/meta.dart';

/// The interactions, reached through `Analytika.interactions`: the errors
/// shown, the retries, the searches and the tabs the app records, and the
/// interactions of each session, the captured ones included.
///
/// ```dart
/// Analytika.interactions.errorShown(AppIds.loadFailed);
/// Analytika.interactions.retried(AppIds.reload);
/// final taps = Analytika.interactions
///     .ofSession(sessionId)
///     .value
///     .whereType<TapInteraction>();
/// ```
///
/// A write never throws: before `Analytika.initialize()` it is kept in
/// memory. A read throws an
/// `AnalytikaException` before `Analytika.initialize()`.
final class InteractionBook {
  static final ObservableEquality<List<AnalytikaInteraction>> _sameInteractions = ReadEqualities.listsBy(
    (interaction) => interaction.toJson(),
  );

  /// The interactions of `Analytika.interactions`, which is how an app
  /// reaches them.
  @internal
  const InteractionBook.internal();

  /// Records that the error [error] was shown to the user on the screen on
  /// top, which `Analytika.screens.performance` counts.
  void errorShown(AnalytikaId error) =>
      AnalytikaState.record(InteractionDraft(kind: InteractionKind.errorShown, target: _targetOf(error)));

  /// Records that the user tried [action] again after an error.
  void retried(AnalytikaId action) =>
      AnalytikaState.record(InteractionDraft(kind: InteractionKind.retry, target: _targetOf(action)));

  /// Records a search of a query [queryLength] characters long that gave
  /// [resultCount] results. The query itself is never recorded, nor a
  /// search with a negative length or count, which no search has.
  void searched({required int queryLength, required int resultCount}) {
    if (queryLength < 0 || resultCount < 0) return;
    AnalytikaState.record(
      InteractionDraft(
        kind: InteractionKind.search,
        amount: queryLength,
        detail: InteractionDetail(resultCount: resultCount),
      ),
    );
  }

  /// Records that the group of tabs [tabs] selected the tab [index], for
  /// tabs without a `TabController`, such as a `NavigationBar`. A
  /// `TrackedTabs` calls it for a `TabBar`. A negative [index], which
  /// names no tab, is not recorded.
  void tabChanged({required AnalytikaId tabs, required int index}) {
    if (index < 0) return;
    AnalytikaState.record(InteractionDraft(kind: InteractionKind.tabChanged, target: _targetOf(tabs), amount: index));
  }

  /// The interactions of the session [session], in their order, empty
  /// when no session has this id.
  AnalytikaObservable<List<AnalytikaInteraction>> ofSession(SessionId session) => AnalytikaObservable.query(
    read: (queries) => queries.interactions.ofSession(session),
    same: _sameInteractions,
    tables: const [AnalytikaTable.interactions],
  );

  static AnalytikaTarget _targetOf(AnalytikaId id) => AnalytikaTarget(label: id.name, source: TargetSource.id);
}
