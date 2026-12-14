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
import 'package:fiber_app_analytika/src/screen/navigation/shown_screen.dart';
import 'package:fiber_app_analytika/src/screen/section/live_sections.dart';
import 'package:meta/meta.dart';

/// The visit of the screen on top: its row, and its counters, written as
/// they change.
@internal
final class LiveVisit implements VisitCounters {
  /// The id of its row.
  @override
  final VisitId id;

  /// The screen visited.
  final ShownScreen screen;

  /// The time the screen was on top with the app in the foreground.
  final ActiveClock clock;

  /// The time the screen was visible: on top, in the foreground, and no
  /// dialog, sheet or menu over it.
  final ActiveClock visible;

  /// The sections the visit showed.
  final LiveSections sections = LiveSections();

  /// The deepest scroll of each scrollable of the screen.
  final Map<ScrollableName, int> scrolls = {};

  /// The scrollables whose depth was not written yet.
  final Set<ScrollableName> unwrittenScrolls = {};

  /// The last step of depth of each scrollable added to the replay.
  final Map<ScrollableName, int> replayedSteps = {};

  /// When the screen arrived, on the wall clock of the device, to leave
  /// out of its stable render the frames drawn before.
  final DateTime arrivedAt;
  Duration? _smoothSince;
  int _smoothFrames = 0;
  bool _isForeground;
  int _overlays = 0;

  /// The time from the push to the first frame, once measured.
  @override
  Duration? firstFrame;

  /// The deepest scroll of a vertical list, from 0 to 100.
  @override
  int? maxScrollPercent;

  /// The visible time before the first interaction, once there is one.
  @override
  Duration? firstInteraction;

  /// How many frames were drawn.
  @override
  int frames = 0;

  /// How many frames were over the budget.
  @override
  int jankyFrames = 0;

  /// How many frames were over the budget while the screen was visible.
  @override
  int slowFrames = 0;

  /// The longest frame.
  @override
  Duration? worstFrame;

  /// How many taps, double taps and long presses it had.
  @override
  int taps = 0;

  /// How many dead taps it had.
  @override
  int deadTaps = 0;

  /// How many bursts of rage taps it had.
  @override
  int rageTaps = 0;

  /// How many times a text field got the focus.
  @override
  int fieldsFocused = 0;

  /// How many times the keyboard came up.
  @override
  int keyboardShows = 0;

  /// How many snack bars showed.
  @override
  int snackBars = 0;

  /// How many errors appeared under text fields.
  @override
  int fieldErrors = 0;

  /// How many sections became seen.
  @override
  int sectionsSeen = 0;

  /// How many errors the app reported with `errorShown`.
  @override
  int errorsShown = 0;

  /// The time from the arrival to the end of the first frame of the first
  /// run of `SlowScreen.stableFrames` frames within the budget, once there
  /// is one.
  @override
  Duration? stableRender;

  /// The visit of [screen], in the row [id], the app in the foreground
  /// when [isForeground].
  LiveVisit({required this.id, required this.screen, required bool isForeground, required this.arrivedAt})
    : clock = ActiveClock(isForeground),
      visible = ActiveClock(isForeground),
      _isForeground = isForeground;

  @override
  Duration get activeTime => clock.elapsed;

  @override
  Duration get visibleTime => visible.elapsed;

  /// Whether the screen is visible now.
  bool get isVisible => _isForeground && _overlays == 0;

  /// Takes the app to the foreground when [isForeground], or to the
  /// background.
  void foreground(bool isForeground) {
    _isForeground = isForeground;
    if (isForeground) {
      clock.resume();
    } else {
      clock.pause();
    }
    _applyVisibility();
  }

  /// Counts one more dialog, sheet or menu over the screen.
  void overlayOpened() {
    _overlays++;
    _applyVisibility();
  }

  /// Counts one dialog, sheet or menu less over the screen.
  void overlayClosed() {
    if (_overlays > 0) {
      _overlays--;
    }
    _applyVisibility();
  }

  /// Counts an interaction of [kind] in the counter of this visit it
  /// moves, and returns whether it moved one.
  ///
  /// A tap, a double tap, a long press and a dead tap are also the first
  /// interaction of the visit when it had none.
  bool count(InteractionKind kind) {
    switch (kind) {
      case InteractionKind.tap || InteractionKind.doubleTap || InteractionKind.longPress:
        taps++;
        interacted();
      case InteractionKind.deadTap:
        deadTaps++;
        interacted();
      case InteractionKind.rageTap:
        rageTaps++;
      case InteractionKind.errorShown:
        errorsShown++;
      case _:
        return false;
    }
    return true;
  }

  /// Keeps the visible time now as the time to the first interaction,
  /// unless there was one already.
  void interacted() => firstInteraction ??= visible.elapsed;

  /// Keeps [percent] as [maxScrollPercent] when it is deeper than the one
  /// kept, and returns whether it was.
  bool keepScroll(int percent) {
    final kept = maxScrollPercent;
    if (kept != null && percent <= kept) return false;
    maxScrollPercent = percent;
    return true;
  }

  /// Keeps [percent] as the depth of [scrollable] when it is deeper than
  /// the one kept, and returns whether it was.
  bool keepScrollOf({required ScrollableName scrollable, required int percent}) {
    final kept = scrolls[scrollable];
    if (kept != null && percent <= kept) return false;
    scrolls[scrollable] = percent;
    unwrittenScrolls.add(scrollable);
    return true;
  }

  /// Counts one frame that took [span], janky when it is over [budget].
  void countFrame({required Duration span, required Duration budget}) {
    frames++;
    if (span > budget) {
      jankyFrames++;
      if (isVisible) {
        slowFrames++;
      }
    }
    final worst = worstFrame;
    if (worst == null || span > worst) {
      worstFrame = span;
    }
  }

  /// Counts toward the stable render a frame that ended at [end] on the
  /// wall clock of the device, janky when [isJanky], and returns whether
  /// the render became stable with it.
  ///
  /// A frame that ended before the arrival is left out.
  bool countStableFrame({required DateTime end, required bool isJanky}) {
    if (stableRender != null || end.isBefore(arrivedAt)) return false;
    if (isJanky) {
      _smoothSince = null;
      _smoothFrames = 0;
      return false;
    }
    _smoothSince ??= end.difference(arrivedAt);
    _smoothFrames++;
    if (_smoothFrames < SlowScreen.stableFrames) return false;
    stableRender = _smoothSince;
    return true;
  }

  /// Takes the run of frames within the budget in progress as the stable
  /// render, as when the visit ends while the screen stopped drawing.
  void settleStableRender() => stableRender ??= _smoothSince;

  /// The step of depth [percent] reaches when it is past the last step of
  /// [scrollable] added to the replay, `null` otherwise, and keeps it.
  int? takeReplayStep({required ScrollableName scrollable, required int percent}) {
    final step = percent - percent % LiveSession.replayScrollStep;
    final last = replayedSteps[scrollable];
    if (last != null && step <= last) return null;
    replayedSteps[scrollable] = step;
    return step;
  }

  void _applyVisibility() {
    if (isVisible) {
      visible.resume();
    } else {
      sections.hideAll(visible.elapsed);
      visible.pause();
    }
  }
}
