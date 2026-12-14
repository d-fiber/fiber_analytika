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

import 'dart:ui';

import 'package:clock/clock.dart';
import 'package:fiber_analytika/recording.dart';
import 'package:fiber_app_analytika/src/screen/navigation/shown_screen.dart';
import 'package:fiber_app_analytika/src/screen/visit/live_visit.dart';
import 'package:fiber_app_analytika/src/screen/visit/screen_insights.dart';
import 'package:fiber_app_analytika/src/screen/visit/visit_writer.dart';
import 'package:flutter/scheduler.dart';
import 'package:meta/meta.dart';

/// The visit of the screen on top while a session is recorded: it opens
/// the visit, counts what happens on the screen, and writes it.
///
/// The services own the session and tell this recorder, through
/// `AnalytikaLink`, when it starts, when the app changes state and when it
/// ends; the capture tells it when a screen shows and everything that
/// happens on the screen itself (a dialog over it, a scroll, a frame, a
/// section seen).
///
/// The counters are written as they change; the scroll is written at most
/// once per frame, at its end, so that a fling costs one write per frame
/// rather than one per pixel.
@internal
final class VisitRecorder {
  /// Where the visits are written.
  final ScreenRecords records;

  /// What counts the taps and sections in the insights.
  final ScreenInsights insights;
  final VisitWriter _visits;
  final MonotonicClock _time;
  final ActiveClock _clock;
  LiveSession? _session;
  LiveVisit? _visit;
  Duration _frameBudget = _defaultFrameBudget;
  bool _isScrollWriteScheduled = false;
  bool _isStopped = false;

  /// Whether the frames of the visit on top are counted, as the capture of
  /// the app sets it through `AnalytikaRecording.isRecordingFrames`.
  bool isRecordingFrames = true;

  /// The budget of a frame on a display of 60 Hz, kept when the display
  /// gives no refresh rate.
  static const Duration _defaultFrameBudget = Duration(microseconds: 16667);

  /// A recorder writing to [records], the time of the rows from [_time]
  /// and the time of the first frame from [_clock].
  VisitRecorder({required this.records, required this._time, required this._clock})
    : insights = ScreenInsights(records),
      _visits = VisitWriter(records);

  /// The visit on top, `null` while none is recorded.
  LiveVisit? get visit => _visit;

  /// The id of the row of the visit on top, `null` while none is recorded.
  VisitId? get visitId => _visit?.id;

  /// Whether a visit is recorded and its screen is visible: in the
  /// foreground and no dialog, sheet or menu over it.
  bool get isScreenVisible => _visit?.isVisible ?? false;

  /// Reads the refresh rate of the display of [dispatcher], so that a frame
  /// is janky when it takes longer than one refresh.
  void measureDisplay(PlatformDispatcher dispatcher) {
    final rate = firstViewOf(dispatcher)?.display.refreshRate ?? 0;
    _frameBudget = rate > 0
        ? Duration(microseconds: (Duration.microsecondsPerSecond / rate).round())
        : _defaultFrameBudget;
  }

  /// Opens the visit of [screen] in [session], arrived by [arrival] at
  /// [now], measuring its first frame when it was pushed.
  void open({
    required ShownScreen screen,
    required LiveSession session,
    required ScreenArrival arrival,
    required DateTime now,
    required bool isForeground,
  }) {
    guardWrite(
      action: 'open the visit of ${screen.name.value}',
      write: () {
        session.visits++;
        final isPingPong = session.visitClosesPingPong(screen.name);
        final visit = LiveVisit(
          id: _visits.insert(
            sessionId: session.id,
            screen: screen.name,
            position: session.visits,
            depth: screen.depth,
            arrival: arrival,
            openedAt: now,
            arguments: screen.arguments,
            parameters: screen.parameters,
            isPingPong: isPingPong,
          ),
          screen: screen,
          isForeground: isForeground,
          arrivedAt: clock.now().toUtc(),
        );
        _session = session;
        _visit = visit;
        if (arrival == ScreenArrival.push) {
          _measureFirstFrame(visit);
        }
      },
    );
  }

  /// Ends the visit on top as [exit] at [at], with the time of its session
  /// up to then, in one transaction.
  void close({required ScreenExit exit, required DateTime at}) {
    final session = _session;
    final visit = _visit;
    if (visit == null || session == null) return;
    guardWrite(
      action: 'close the visit',
      write: () {
        visit
          ..foreground(false)
          ..settleStableRender();
        records.inTransaction(() {
          write(exit: exit, closedAt: at);
          records.touchSession(id: session.id, endedAt: at, activeTime: session.clock.elapsed);
        });
      },
    );
    _session = null;
    _visit = null;
  }

  /// Writes [draft], made at [at], to [session] and the visit on top, with
  /// the counter of the visit it moves and the insights it counts, in one
  /// transaction.
  void interaction({required LiveSession session, required InteractionDraft draft, required DateTime at}) {
    final visit = _visit;
    final isMovingVisit = visit != null && visit.count(draft.kind);
    guardWrite(
      action: 'write the interaction ${draft.kind.name}',
      write: () => records.inTransaction(() {
        records.insertInteraction(sessionId: session.id, visitId: visit?.id, at: at, draft: draft);
        if (isMovingVisit) {
          _visits.write(visit: visit);
        }
        insights.countTap(session: session, visit: visit, draft: draft, at: at);
      }),
    );
  }

  /// Stops the writes waiting for the end of a frame, before the store
  /// closes.
  void stop() => _isStopped = true;

  /// Writes the visit on top, its scrolls and its sections, ending it as
  /// [exit] at [closedAt] when they are given, telling the streams unless
  /// [isNotifying] is `false`.
  void write({ScreenExit? exit, DateTime? closedAt, bool isNotifying = true}) {
    final visit = _visit;
    if (visit == null) return;
    _visits
      ..writeScrolls(visit)
      ..writeSections(visit: visit, sections: visit.sections.all, now: visit.visible.elapsed)
      ..write(visit: visit, exit: exit, closedAt: closedAt, isNotifying: isNotifying);
  }

  /// Takes the app to the foreground when [isForeground], or to the
  /// background, which stops counting the time of the visit on top.
  void foreground(bool isForeground) {
    if (isForeground) {
      _change((visit) => visit.foreground(true));
    } else {
      _visit?.foreground(false);
    }
  }

  /// Counts a dialog, a sheet or a menu opened over the visit on top,
  /// which stops counting its visible time.
  void overlayOpened() => _change((visit) => visit.overlayOpened());

  /// Counts a dialog, a sheet or a menu closed over the visit on top.
  void overlayClosed() => _change((visit) => visit.overlayClosed());

  /// Keeps the first interaction of the visit on top, a scroll by the user
  /// or a tap, unless it had one.
  void interacted() {
    if (_visit?.firstInteraction == null) {
      _change((visit) => visit.interacted());
    }
  }

  /// Counts a text field focused on the visit on top.
  void fieldFocused() => _change((visit) {
    visit
      ..fieldsFocused += 1
      ..interacted();
  });

  /// Counts the keyboard of the system coming up on the visit on top.
  void keyboardShown() => _change((visit) => visit.keyboardShows++);

  /// Counts a snack bar shown on the visit on top.
  void snackBarShown() => _change((visit) => visit.snackBars++);

  /// Counts an error appearing under a text field of the visit on top,
  /// and adds it to the replay of the session.
  void fieldErrorShown() {
    final session = _session;
    final visit = _visit;
    if (session == null || visit == null) return;
    visit.fieldErrors++;
    final at = _time.now();
    guardWrite(
      action: 'write the visit',
      write: () => records.inTransaction(() {
        _visits.write(visit: visit);
        insights.addReplay(session: session, at: at, kind: ReplayKind.fieldErrors, amount: 1);
      }),
    );
  }

  /// Keeps [percent] as the scroll of the visit on top when it is deeper
  /// than the one kept, written at the end of the frame.
  void scrolled(int percent) {
    if (_visit?.keepScroll(percent) ?? false) {
      _scheduleScrollWrite();
    }
  }

  /// Keeps [percent] as the depth of [scrollable] of the visit on top, and
  /// as its scroll when the scrollable is [isVertical], when it is deeper,
  /// written at the end of the frame.
  void scrolledIn({required ScrollableName scrollable, required int percent, required bool isVertical}) {
    final visit = _visit;
    if (visit == null) return;
    final isDeeper = visit.keepScrollOf(scrollable: scrollable, percent: percent);
    final isDeeperScreen = isVertical && visit.keepScroll(percent);
    if (isDeeper || isDeeperScreen) {
      _scheduleScrollWrite();
    }
  }

  /// Takes [visible] as the sections of the visit on top that show enough
  /// now, as [options] describes the rule, writing those that became seen,
  /// and returns how long until the next one can become seen.
  Duration? measureSections({required Set<SectionName> visible, required SectionOptions options}) {
    final visit = _visit;
    if (visit == null || !visit.isVisible) return null;
    final now = visit.visible.elapsed;
    final seen = visit.sections.measure(
      visible: visible,
      now: now,
      seenAfter: options.seenAfter,
      maxSections: options.maxSections,
    );
    final session = _session;
    if (seen.isNotEmpty && session != null) {
      visit.sectionsSeen += seen.length;
      final at = _time.now();
      guardWrite(
        action: 'write the sections',
        write: () => records.inTransaction(() {
          _visits
            ..writeSections(visit: visit, sections: seen, now: now)
            ..write(visit: visit);
          for (final section in seen) {
            insights.countSection(session: session, section: section.name, at: at);
          }
        }),
      );
    }
    return visit.sections.untilNextSeen(now: now, seenAfter: options.seenAfter);
  }

  /// Counts [timings] in the visit on top, each frame longer than the
  /// budget of the display as janky, and writes them when one was.
  void addFrames(List<FrameTiming> timings) {
    final visit = _visit;
    if (visit == null || !isRecordingFrames) return;
    final janky = visit.jankyFrames;
    var isNowStable = false;
    for (final timing in timings) {
      final span = timing.totalSpan;
      visit.countFrame(span: span, budget: _frameBudget);
      final end = DateTime.fromMicrosecondsSinceEpoch(
        timing.timestampInMicroseconds(FramePhase.rasterFinishWallTime),
        isUtc: true,
      );
      if (visit.countStableFrame(end: end, isJanky: span > _frameBudget)) {
        isNowStable = true;
      }
    }
    if (visit.jankyFrames != janky || isNowStable) {
      guardWrite(
        action: 'write the frames',
        write: () => _visits.write(visit: visit),
      );
    }
  }

  /// Applies [change] to the visit on top and writes it at once.
  void _change(void Function(LiveVisit visit) change) {
    final visit = _visit;
    if (visit == null) return;
    change(visit);
    guardWrite(
      action: 'write the visit',
      write: () => _visits.write(visit: visit),
    );
  }

  void _scheduleScrollWrite() {
    if (_isScrollWriteScheduled) return;
    _isScrollWriteScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _isScrollWriteScheduled = false;
      final visit = _visit;
      final session = _session;
      if (_isStopped || visit == null || session == null) return;
      _writeScrolls(visit: visit, session: session);
    });
  }

  /// Writes the scrolls of [visit] and adds to the replay of [session]
  /// each step of depth they passed.
  void _writeScrolls({required LiveVisit visit, required LiveSession session}) {
    final at = _time.now();
    guardWrite(
      action: 'write the scroll',
      write: () => records.inTransaction(() {
        for (final scrollable in visit.unwrittenScrolls) {
          final step = visit.takeReplayStep(scrollable: scrollable, percent: visit.scrolls[scrollable] ?? 0);
          if (step != null) {
            insights.addReplay(session: session, at: at, kind: ReplayKind.scroll, name: scrollable.value, amount: step);
          }
        }
        _visits
          ..writeScrolls(visit)
          ..write(visit: visit);
      }),
    );
  }

  void _measureFirstFrame(LiveVisit visit) {
    final pushedAt = _clock.elapsed;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      visit.firstFrame = _clock.elapsed - pushedAt;
    });
  }
}
