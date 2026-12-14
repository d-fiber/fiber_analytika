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
import 'package:fiber_app_analytika/src/app_state.dart';
import 'package:fiber_app_analytika/src/capture/focus_tracker.dart';
import 'package:fiber_app_analytika/src/capture/scroll/scroll_follower.dart';
import 'package:fiber_app_analytika/src/capture/scroll/scroll_stop_detector.dart';
import 'package:fiber_app_analytika/src/capture/tap/gesture_kind.dart';
import 'package:fiber_app_analytika/src/capture/tap/last_gesture.dart';
import 'package:fiber_app_analytika/src/capture/tap/rage_tap_options.dart';
import 'package:fiber_app_analytika/src/capture/tap/tap_classifier.dart';
import 'package:fiber_app_analytika/src/capture/tap/tap_target.dart';
import 'package:fiber_app_analytika/src/capture/tap/target_resolver.dart';
import 'package:fiber_app_analytika/src/recording/analytika_recording.dart';
import 'package:fiber_app_analytika/src/widgets/analytika_ignore.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// Captures the interactions of the whole app without any widget around
/// it: taps, long presses, double taps, rage taps, dead taps, the time
/// spent in text fields, and how far each screen scrolled. Nothing inside
/// an `AnalytikaIgnore` is recorded.
///
/// It only observes the pointers, so the app behaves the same with it.
@internal
final class PointerCapture {
  /// How long after a gesture the closing of a dialog is put down to it.
  static const Duration gestureWindow = Duration(seconds: 1);
  final TapClassifier _classifier;
  final ActiveClock _clock = ActiveClock(true);
  final Map<int, _Press> _presses = {};
  final FocusTracker _focus = FocusTracker();
  final ScrollFollower _scroll = ScrollFollower();
  final ScrollStopDetector _stops = ScrollStopDetector();
  LastGesture? _lastGesture;
  bool _isListening = false;

  /// A capture finding the bursts of rage taps as [rageTaps] says.
  PointerCapture(RageTapOptions rageTaps) : _classifier = TapClassifier(rageTaps);

  /// Listens to the pointers, for the taps, the rage taps and the
  /// scrolls, and to the focus, for the fields. Does nothing while it
  /// listens.
  void start() {
    if (_isListening) return;
    _isListening = true;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointerEvent);
    _focus.start();
  }

  /// Stops listening, writing the text field that has the focus.
  void stop() {
    if (!_isListening) return;
    _isListening = false;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointerEvent);
    _stops.stop();
    _presses.clear();
    _focus.stop();
    _scroll.stop();
  }

  /// How the overlay closing now was closed, read from the last gesture of
  /// the user.
  OverlayDismissal dismissal() {
    final last = _lastGesture;
    if (last == null || _clock.elapsed - last.at > gestureWindow) {
      return OverlayDismissal.other;
    }
    return switch (last.kind) {
      GestureKind.barrierTap => OverlayDismissal.barrierTap,
      GestureKind.drag => OverlayDismissal.swipe,
      GestureKind.tap || GestureKind.deadTap => OverlayDismissal.button,
    };
  }

  /// Handles [event], after the widgets under it did: a list that stopped
  /// while they handled it was stopped by it.
  void _onPointerEvent(PointerEvent event) {
    final isScrollStopped = _stops.takeStop();
    switch (event) {
      case PointerDownEvent():
        _onPointerDown(event: event, isScrollStopped: isScrollStopped);
      case PointerMoveEvent():
        _onPointerMove(event);
      case PointerUpEvent():
        _onPointerUp(event);
      case PointerCancelEvent():
        _presses.remove(event.pointer);
      case PointerScrollEvent() || PointerPanZoomStartEvent():
        _followScrollAt(event);
      default:
        break;
    }
  }

  void _onPointerDown({required PointerDownEvent event, required bool isScrollStopped}) {
    if (event.kind == PointerDeviceKind.mouse && event.buttons != kPrimaryMouseButton) {
      return;
    }
    _presses[event.pointer] = _Press(
      position: event.position,
      downAt: _clock.elapsed,
      isScrollStopped: isScrollStopped,
    );
    final hit = _hitAt(event);
    if (hit != null) {
      if (!isIgnoredPath(hit.path)) {
        _scroll.follow(hit.path);
      }
      _stops.watch(hit.path);
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    final press = _presses[event.pointer];
    if (press != null && (event.position - press.position).distance > kTouchSlop) {
      press.isMoved = true;
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    final press = _presses.remove(event.pointer);
    if (press == null) return;
    AnalytikaAppState.scans.request();
    if (press.isMoved || press.isScrollStopped) {
      _lastGesture = LastGesture(kind: GestureKind.drag, at: _clock.elapsed);
      return;
    }
    final hit = _hitAt(event);
    if (hit == null || hit.path.isEmpty || isIgnoredPath(hit.path)) return;
    final now = _clock.elapsed;
    final target = describeTap(hit.path);
    final isDouble = _classifier.isDoubleTap(position: press.position, time: now);
    final kind = _kindOf(target: target, isLong: TapClassifier.isLongPress(now - press.downAt), isDouble: isDouble);
    _lastGesture = LastGesture(
      kind: _gestureOf(target: target, kind: kind),
      at: now,
    );
    final size = hit.view.size;
    final x = _fraction(value: press.position.dx, extent: size.width);
    final y = _fraction(value: press.position.dy, extent: size.height);
    AnalytikaRecording.record(InteractionDraft(kind: kind, target: target.target, x: x, y: y));
    final burst = _classifier.burst(position: press.position, time: now);
    if (burst != null) {
      AnalytikaRecording.record(
        InteractionDraft(kind: InteractionKind.rageTap, target: target.target, x: x, y: y, amount: burst),
      );
    }
  }

  /// The kind of a tap on [target]: a long press when it reacts to one, a
  /// double tap or a plain tap when it reacts to a tap, a dead tap
  /// otherwise.
  ///
  /// [isDouble] is read before, even for a long press, so that the
  /// classifier always sees the previous tap.
  static InteractionKind _kindOf({required TapTarget target, required bool isLong, required bool isDouble}) {
    if (isLong) {
      return target.isReactingToLongPress ? InteractionKind.longPress : InteractionKind.deadTap;
    }
    if (!target.isInteractive) return InteractionKind.deadTap;
    return isDouble ? InteractionKind.doubleTap : InteractionKind.tap;
  }

  /// The gesture a tap of [kind] on [target] leaves, to tell later how an
  /// overlay was closed.
  static GestureKind _gestureOf({required TapTarget target, required InteractionKind kind}) {
    if (target.isBarrier) return GestureKind.barrierTap;
    return kind == InteractionKind.deadTap ? GestureKind.deadTap : GestureKind.tap;
  }

  void _followScrollAt(PointerEvent event) {
    final hit = _hitAt(event);
    if (hit != null && !isIgnoredPath(hit.path)) {
      _scroll.follow(hit.path);
    }
  }

  /// The render view [event] is in and the elements down to the widget
  /// under it, `null` when the app shows nothing there yet.
  static _Hit? _hitAt(PointerEvent event) {
    final root = WidgetsBinding.instance.rootElement;
    if (root == null) return null;
    for (final view in RendererBinding.instance.renderViews) {
      if (view.flutterView.viewId != event.viewId) continue;
      final result = HitTestResult();
      view.hitTest(result, position: event.position);
      return _Hit(
        view: view,
        path: hitPath(root: root, result: result),
      );
    }
    return null;
  }

  static double _fraction({required double value, required double extent}) =>
      extent <= 0 ? 0 : ((value / extent).clamp(0, 1) * 1000).roundToDouble() / 1000;
}

/// A pointer down on the app, until it goes up.
final class _Press {
  /// Where it went down, in the coordinates of its view.
  final Offset position;

  /// When it went down, on the clock of the capture.
  final Duration downAt;

  /// Whether it stopped a list that was still scrolling, which a tap on
  /// the row under it is not.
  final bool isScrollStopped;

  /// Whether it moved further than the slop of a tap.
  bool isMoved = false;

  _Press({required this.position, required this.downAt, required this.isScrollStopped});
}

/// The render view a pointer is in, and the elements from the top of the
/// app down to the widget under it.
final class _Hit {
  /// The render view, whose size the position of a tap is relative to.
  final RenderView view;

  /// The elements, the top of the app first.
  final List<Element> path;

  const _Hit({required this.view, required this.path});
}
