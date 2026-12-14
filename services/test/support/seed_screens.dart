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

/// The screens of an app, as a test of the services prepares them: the
/// visits, their taps, sections, scrolls and frames, written straight
/// through the `ScreenRecords` the services hand out, in the sessions the
/// services record.
///
/// The services never see the screens of the app: the app attaches them
/// to `AnalytikaLink`. A test of the services has no app, so it attaches
/// these instead and writes the rows a screen would have produced, then
/// reads them back through `Analytika`.
///
/// ```dart
/// await startAnalytikaForTest(database: database);
/// seedScreen(screen: const ScreenName('/cart'));
/// Analytika.screens.current.value!.screen; // /cart
/// ```
final class SeedScreens implements AnalytikaScreenPort {
  static final SeedScreens _instance = SeedScreens._();
  _SeedVisit? _visit;
  ScreenName? _screen;
  int _depth = 1;
  List<ScreenParameter> _parameters = const [];
  bool _isOpen = false;

  SeedScreens._();

  /// Attaches the seeded screens to `AnalytikaLink`.
  static void attach() => AnalytikaLink.attach(_instance);

  @override
  VisitId? get visitId => _instance._visit?.id;

  @override
  void opened() => _isOpen = true;

  @override
  void started() {}

  @override
  void sessionStarted({required ScreenArrival arrival, required DateTime now}) => _open(arrival: arrival, now: now);

  @override
  void sessionEnded({required ScreenExit exit, required DateTime at}) => _close(exit: exit, at: at);

  @override
  void foreground(bool isForeground) {
    final visit = _visit;
    if (visit == null) return;
    if (isForeground) {
      visit.clock.resume();
    } else {
      visit.clock.pause();
    }
  }

  @override
  void flush({required bool isNotifying}) {
    final visit = _visit;
    final records = AnalytikaLink.records;
    if (visit == null || records == null) return;
    records.writeVisit(visit: visit, isNotifying: isNotifying);
  }

  @override
  void interaction({required InteractionDraft draft, required DateTime at}) {
    final session = AnalytikaLink.session;
    final records = AnalytikaLink.records;
    if (session == null || records == null) return;
    final visit = _visit;
    records.inTransaction(() {
      records.insertInteraction(sessionId: session.id, visitId: visit?.id, at: at, draft: draft);
      if (visit != null && visit.count(draft.kind)) {
        records.writeVisit(visit: visit);
      }
      final x = draft.x;
      final y = draft.y;
      if (visit != null && x != null && y != null) {
        records.countInHeatmap(screen: visit.screen, kind: draft.kind, x: x, y: y);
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
    });
  }

  @override
  void stopping() {
    _isOpen = false;
    _screen = null;
  }

  @override
  void closed() {
    _isOpen = false;
    _visit = null;
  }

  void _open({required ScreenArrival arrival, required DateTime now}) {
    final session = AnalytikaLink.session;
    final records = AnalytikaLink.records;
    final screen = _screen;
    if (session == null || records == null || screen == null) return;
    session.visits++;
    final isPingPong = session.visitClosesPingPong(screen);
    _visit = _SeedVisit(
      id: records.insertVisit(
        sessionId: session.id,
        screen: screen,
        position: session.visits,
        depth: _depth,
        arrival: arrival,
        openedAt: now,
        isPingPong: isPingPong,
        parameters: _parameters,
      ),
      screen: screen,
      isForeground: AnalytikaLink.isForeground,
    );
  }

  void _close({required ScreenExit exit, required DateTime at}) {
    final visit = _visit;
    final session = AnalytikaLink.session;
    final records = AnalytikaLink.records;
    _visit = null;
    if (visit == null || session == null || records == null) return;
    records.inTransaction(() {
      records
        ..writeVisit(visit: visit, exit: exit, closedAt: at)
        ..touchSession(id: session.id, endedAt: at, activeTime: session.clock.elapsed);
    });
  }
}

/// The visit on top of the seeded screens, with the counters its rows
/// keep.
final class _SeedVisit implements VisitCounters {
  @override
  final VisitId id;

  final ScreenName screen;

  final ActiveClock clock;

  @override
  Duration? firstFrame;

  @override
  int? maxScrollPercent;

  @override
  Duration? firstInteraction;

  @override
  int frames = 0;

  @override
  int jankyFrames = 0;

  @override
  int slowFrames = 0;

  @override
  Duration? worstFrame;

  @override
  int taps = 0;

  @override
  int deadTaps = 0;

  @override
  int rageTaps = 0;

  @override
  int fieldsFocused = 0;

  @override
  int keyboardShows = 0;

  @override
  int snackBars = 0;

  @override
  int fieldErrors = 0;

  @override
  int sectionsSeen = 0;

  @override
  int errorsShown = 0;

  @override
  Duration? stableRender;

  _SeedVisit({required this.id, required this.screen, required bool isForeground}) : clock = ActiveClock(isForeground);

  @override
  Duration get activeTime => clock.elapsed;

  @override
  Duration get visibleTime => clock.elapsed;

  bool count(InteractionKind kind) {
    switch (kind) {
      case InteractionKind.tap || InteractionKind.doubleTap || InteractionKind.longPress:
        taps++;
        firstInteraction ??= clock.elapsed;
      case InteractionKind.deadTap:
        deadTaps++;
        firstInteraction ??= clock.elapsed;
      case InteractionKind.rageTap:
        rageTaps++;
      case InteractionKind.errorShown:
        errorsShown++;
      case _:
        return false;
    }
    return true;
  }
}

/// Ends the visit on top as [exit] and opens the visit of [screen] at
/// [depth] with [parameters], arrived by [arrival], in the session being
/// recorded; no visit when [screen] is `null`.
void seedScreen({
  required ScreenName? screen,
  ScreenExit exit = ScreenExit.covered,
  ScreenArrival arrival = ScreenArrival.push,
  int depth = 1,
  List<ScreenParameter> parameters = const [],
}) {
  SeedScreens.attach();
  final seeds = SeedScreens._instance
    .._screen = screen
    .._depth = depth
    .._parameters = parameters;
  final time = AnalytikaLink.time;
  if (!seeds._isOpen || time == null || AnalytikaLink.session == null) return;
  final now = time.now();
  seeds
    .._close(exit: exit, at: now)
    .._open(arrival: arrival, now: now);
}

/// Writes [sections] as seen on the visit on top, each one a use of its
/// feature and a step of the replay of the session.
void seedSections(List<SectionName> sections) {
  final visit = SeedScreens._instance._visit;
  final session = AnalytikaLink.session;
  final records = AnalytikaLink.records;
  final time = AnalytikaLink.time;
  if (visit == null || session == null || records == null || time == null) {
    return;
  }
  final at = time.now();
  records.inTransaction(() {
    for (final section in sections) {
      visit.sectionsSeen++;
      records
        ..saveSection(
          visitId: visit.id,
          name: section,
          firstVisibleAt: Duration.zero,
          seenAt: Duration.zero,
          visibleTime: Duration.zero,
          order: visit.sectionsSeen,
        )
        ..countFeature(kind: FeatureKind.section, name: FeatureName(section.value), at: at, sessionId: session.id);
      if (session.takeReplayStep()) {
        records.insertReplay(sessionId: session.id, at: at, kind: ReplayKind.sectionSeen, name: section.value);
      }
    }
    records.writeVisit(visit: visit);
  });
}

/// Writes [percent] as the depth of [scrollable] of the visit on top, with
/// the [steps] of its replay.
void seedScroll({required ScrollableName scrollable, required int percent, List<int> steps = const []}) {
  final visit = SeedScreens._instance._visit;
  final session = AnalytikaLink.session;
  final records = AnalytikaLink.records;
  final time = AnalytikaLink.time;
  if (visit == null || session == null || records == null || time == null) {
    return;
  }
  final at = time.now();
  records.inTransaction(() {
    for (final step in steps) {
      if (session.takeReplayStep()) {
        records.insertReplay(
          sessionId: session.id,
          at: at,
          kind: ReplayKind.scroll,
          name: scrollable.value,
          amount: step,
        );
      }
    }
    records.saveScroll(visitId: visit.id, scrollable: scrollable, maxPercent: percent);
    visit.maxScrollPercent = percent;
    records.writeVisit(visit: visit);
  });
}

/// Counts an error shown under a field of the visit on top, a step of the
/// replay of the session.
void seedFieldError() {
  final visit = SeedScreens._instance._visit;
  final session = AnalytikaLink.session;
  final records = AnalytikaLink.records;
  final time = AnalytikaLink.time;
  if (visit == null || session == null || records == null || time == null) {
    return;
  }
  final at = time.now();
  visit.fieldErrors++;
  records.inTransaction(() {
    records.writeVisit(visit: visit);
    if (session.takeReplayStep()) {
      records.insertReplay(sessionId: session.id, at: at, kind: ReplayKind.fieldErrors, amount: 1);
    }
  });
}

/// Writes [frames] drawn on the visit on top, [janky] of them over the
/// budget, the slowest taking [worst].
void seedFrames({required int frames, required int janky, required Duration worst}) {
  final visit = SeedScreens._instance._visit;
  final records = AnalytikaLink.records;
  if (visit == null || records == null) return;
  visit
    ..frames += frames
    ..jankyFrames += janky
    ..worstFrame = worst;
  records.writeVisit(visit: visit);
}
