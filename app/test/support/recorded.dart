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

import 'recording_harness.dart';

/// A visit as a test of the app reads it back from its rows: the services
/// give the same fields to an app, which the app itself never reads.
final class ScreenVisit {
  final VisitId id;
  final SessionId sessionId;
  final ScreenName screen;
  final int position;
  final int depth;
  final Map<String, Object?>? arguments;
  final List<ScreenParameter> parameters;
  final ScreenArrival arrival;
  final DateTime openedAt;
  final DateTime? closedAt;
  final ScreenExit? exit;
  final Duration activeTime;
  final Duration visibleTime;
  final Duration? timeToFirstInteraction;
  final Duration? firstFrame;
  final int? maxScrollPercent;
  final List<ScrollDepth> scrolls;
  final int taps;
  final int deadTaps;
  final int rageTaps;
  final int fieldsFocused;
  final int keyboardShows;
  final int snackBars;
  final int fieldErrors;
  final int sectionsSeen;
  final int errorsShown;
  final bool isPingPong;
  final Duration? stableRender;
  final List<SectionVisit> sections;
  final int frames;
  final int jankyFrames;
  final int slowFrames;
  final Duration? worstFrame;

  ScreenVisit._({required VisitRow row, required this.scrolls, required this.sections})
    : id = row.id,
      sessionId = row.sessionId,
      screen = row.screen,
      position = row.position,
      depth = row.depth,
      arguments = row.arguments?.values,
      parameters = row.parameters?.items ?? const [],
      arrival = row.arrival,
      openedAt = row.openedAt,
      closedAt = row.closedAt,
      exit = row.exit,
      activeTime = row.activeTime,
      visibleTime = row.visibleTime,
      timeToFirstInteraction = row.firstInteraction,
      firstFrame = row.firstFrame,
      maxScrollPercent = row.maxScroll,
      taps = row.taps,
      deadTaps = row.deadTaps,
      rageTaps = row.rageTaps,
      fieldsFocused = row.fieldsFocused,
      keyboardShows = row.keyboardShows,
      snackBars = row.snackBars,
      fieldErrors = row.fieldErrors,
      sectionsSeen = row.sectionsSeen,
      errorsShown = row.errorsShown,
      isPingPong = row.isPingPong,
      stableRender = row.stableRender,
      frames = row.frames,
      jankyFrames = row.jankyFrames,
      slowFrames = row.slowFrames,
      worstFrame = row.worstFrame;
}

/// How deep a scrollable of a visit went.
final class ScrollDepth {
  final ScrollableName scrollable;
  final int percent;

  const ScrollDepth({required this.scrollable, required this.percent});
}

/// What a section of a visit showed.
final class SectionVisit {
  final SectionName section;
  final Duration firstVisibleAt;
  final Duration? seenAt;
  final Duration visibleTime;
  final int? order;

  const SectionVisit({
    required this.section,
    required this.firstVisibleAt,
    required this.seenAt,
    required this.visibleTime,
    required this.order,
  });

  /// Whether the section was shown long enough to be seen.
  bool get isSeen => seenAt != null;
}

/// An interaction as a test of the app reads it back from its row.
sealed class AnalytikaInteraction {
  final DateTime at;
  final ScreenName? screen;

  const AnalytikaInteraction({required this.at, required this.screen});
}

final class TapInteraction extends AnalytikaInteraction {
  final TapKind kind;
  final AnalytikaTarget target;
  final double x;
  final double y;

  const TapInteraction({
    required super.at,
    required super.screen,
    required this.kind,
    required this.target,
    required this.x,
    required this.y,
  });
}

final class RageTapInteraction extends AnalytikaInteraction {
  final AnalytikaTarget target;
  final double x;
  final double y;
  final int count;

  const RageTapInteraction({
    required super.at,
    required super.screen,
    required this.target,
    required this.x,
    required this.y,
    required this.count,
  });
}

final class FieldFocusInteraction extends AnalytikaInteraction {
  final AnalytikaTarget field;
  final Duration duration;

  const FieldFocusInteraction({required super.at, required super.screen, required this.field, required this.duration});
}

final class FormStartedInteraction extends AnalytikaInteraction {
  final AnalytikaId form;

  const FormStartedInteraction({required super.at, required super.screen, required this.form});
}

final class FormSubmittedInteraction extends AnalytikaInteraction {
  final AnalytikaId form;

  const FormSubmittedInteraction({required super.at, required super.screen, required this.form});
}

final class FormAbandonedInteraction extends AnalytikaInteraction {
  final AnalytikaId form;
  final AnalytikaTarget? lastField;

  const FormAbandonedInteraction({
    required super.at,
    required super.screen,
    required this.form,
    required this.lastField,
  });
}

final class OverlayOpenedInteraction extends AnalytikaInteraction {
  final ScreenName overlay;
  final OverlayKind kind;

  const OverlayOpenedInteraction({required super.at, required super.screen, required this.overlay, required this.kind});
}

final class OverlayClosedInteraction extends AnalytikaInteraction {
  final ScreenName overlay;
  final OverlayKind kind;
  final OverlayDismissal dismissal;
  final Duration openFor;

  const OverlayClosedInteraction({
    required super.at,
    required super.screen,
    required this.overlay,
    required this.kind,
    required this.dismissal,
    required this.openFor,
  });
}

final class TabChangedInteraction extends AnalytikaInteraction {
  final AnalytikaId tabs;
  final int index;

  const TabChangedInteraction({required super.at, required super.screen, required this.tabs, required this.index});
}

final class OtherInteraction extends AnalytikaInteraction {
  final InteractionKind kind;

  const OtherInteraction({required super.at, required super.screen, required this.kind});
}

/// The visits of [session], the session being recorded by default, with
/// the visit on top as it is now.
List<ScreenVisit> recordedVisits([SessionId? session]) {
  AnalytikaLink.flush();
  final daos = recordingDaos;
  final rows = daos.visits.session(session ?? currentSession()).get();
  final ids = rows.map((row) => row.id).toList();
  final scrolls = <VisitId, List<ScrollDepth>>{};
  for (final row in daos.visits.keys(ids).scrolls()) {
    (scrolls[row.visitId] ??= []).add(ScrollDepth(scrollable: row.scrollable, percent: row.maxPercent));
  }
  final sections = <VisitId, List<SectionVisit>>{};
  for (final row in daos.visits.keys(ids).sections()) {
    (sections[row.visitId] ??= []).add(
      SectionVisit(
        section: row.name,
        firstVisibleAt: row.firstVisibleAt,
        seenAt: row.seenAt,
        visibleTime: row.visibleTime,
        order: row.order,
      ),
    );
  }
  return rows
      .map(
        (row) => ScreenVisit._(row: row, scrolls: scrolls[row.id] ?? const [], sections: sections[row.id] ?? const []),
      )
      .toList();
}

/// The visit on top as it is now, `null` while none is recorded.
ScreenVisit? currentVisitOrNull() {
  final id = AnalytikaLink.visitId;
  if (id == null) return null;
  return recordedVisits().firstWhere((visit) => visit.id == id);
}

/// The visit on top as it is now.
ScreenVisit currentVisit() {
  final id = AnalytikaLink.visitId ?? (throw StateError('No visit.'));
  return recordedVisits().firstWhere((visit) => visit.id == id);
}

/// The interactions of [session], the session being recorded by default,
/// in their order.
List<AnalytikaInteraction> recordedInteractions([SessionId? session]) =>
    recordingDaos.interactions.session(session ?? currentSession()).lines().map(_interactionOf).toList();

AnalytikaInteraction _interactionOf(InteractionLine line) {
  final at = line.at;
  final screen = line.screen;
  final target = line.fullTarget;
  final label = target.label;
  final x = line.x ?? 0;
  final y = line.y ?? 0;
  final amount = line.amount ?? 0;
  final detail = line.detail ?? InteractionDetail.none;
  TapInteraction tapOf(TapKind kind) => TapInteraction(at: at, screen: screen, kind: kind, target: target, x: x, y: y);
  return switch (line.kind) {
    InteractionKind.tap => tapOf(TapKind.tap),
    InteractionKind.doubleTap => tapOf(TapKind.doubleTap),
    InteractionKind.longPress => tapOf(TapKind.longPress),
    InteractionKind.deadTap => tapOf(TapKind.deadTap),
    InteractionKind.rageTap => RageTapInteraction(at: at, screen: screen, target: target, x: x, y: y, count: amount),
    InteractionKind.fieldFocus => FieldFocusInteraction(
      at: at,
      screen: screen,
      field: target,
      duration: Duration(milliseconds: amount),
    ),
    InteractionKind.formStarted => FormStartedInteraction(at: at, screen: screen, form: AnalytikaId(label)),
    InteractionKind.formSubmitted => FormSubmittedInteraction(at: at, screen: screen, form: AnalytikaId(label)),
    InteractionKind.formAbandoned => FormAbandonedInteraction(
      at: at,
      screen: screen,
      form: AnalytikaId(label),
      lastField: detail.lastField,
    ),
    InteractionKind.overlayOpened => OverlayOpenedInteraction(
      at: at,
      screen: screen,
      overlay: ScreenName(label),
      kind: detail.overlay ?? OverlayKind.menu,
    ),
    InteractionKind.overlayClosed => OverlayClosedInteraction(
      at: at,
      screen: screen,
      overlay: ScreenName(label),
      kind: detail.overlay ?? OverlayKind.menu,
      dismissal: detail.dismissal ?? OverlayDismissal.other,
      openFor: Duration(milliseconds: amount),
    ),
    InteractionKind.tabChanged => TabChangedInteraction(
      at: at,
      screen: screen,
      tabs: AnalytikaId(label),
      index: amount,
    ),
    InteractionKind.search ||
    InteractionKind.errorShown ||
    InteractionKind.retry => OtherInteraction(at: at, screen: screen, kind: line.kind),
  };
}
