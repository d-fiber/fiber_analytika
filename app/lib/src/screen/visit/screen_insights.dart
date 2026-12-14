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

import 'package:fiber_analytika/recording.dart';
import 'package:fiber_app_analytika/src/screen/visit/live_visit.dart';
import 'package:meta/meta.dart';

/// Keeps up to date what the insights of the screens read without counting
/// the rows again: the heatmaps, the adoption of the features and the
/// replays.
///
/// Each method runs inside the write of the tap or the section it comes
/// from, so that the insight and its source are one commit.
@internal
final class ScreenInsights {
  /// Where the insights are written.
  final ScreenRecords records;

  /// Insights written to [records].
  const ScreenInsights(this.records);

  /// Counts the tap of [draft], made at [at], in the heatmap of the screen
  /// of [visit], and as a use of its feature when its target is tracked
  /// by an id or a key.
  void countTap({
    required LiveSession session,
    required LiveVisit? visit,
    required InteractionDraft draft,
    required DateTime at,
  }) {
    final x = draft.x;
    final y = draft.y;
    if (visit != null && x != null && y != null) {
      records.countInHeatmap(screen: visit.screen.name, kind: draft.kind, x: x, y: y);
    }
    final target = draft.target;
    if (target == null || !InteractionKind.taps.contains(draft.kind)) return;
    final feature = switch (target.source) {
      TargetSource.id => FeatureKind.trackedId,
      TargetSource.key => FeatureKind.key,
      TargetSource.semantics || TargetSource.type => null,
    };
    if (feature != null) {
      records.countFeature(kind: feature, name: FeatureName(target.label), at: at, sessionId: session.id);
    }
  }

  /// Counts the section [section] seen at [at] as a use of its feature,
  /// and as a step of the replay of [session].
  void countSection({required LiveSession session, required SectionName section, required DateTime at}) {
    records.countFeature(kind: FeatureKind.section, name: FeatureName(section.value), at: at, sessionId: session.id);
    addReplay(session: session, at: at, kind: ReplayKind.sectionSeen, name: section.value);
  }

  /// Writes a step of [kind] at [at] to the replay of [session], unless
  /// its replay reached its limit.
  void addReplay({
    required LiveSession session,
    required DateTime at,
    required ReplayKind kind,
    String? name,
    int? amount,
  }) {
    if (!session.takeReplayStep()) return;
    records.insertReplay(sessionId: session.id, at: at, kind: kind, name: name, amount: amount);
  }
}
