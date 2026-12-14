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

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:fiber_analytika/recording.dart';
import 'package:fiber_app_analytika/src/analytika_app.dart';
import 'package:fiber_app_analytika/src/app_state.dart';
import 'package:fiber_app_analytika/src/recording/analytika_recording.dart';
import 'package:fiber_app_analytika/src/screen/section/screen_scanner.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// The one widget an app places at its top, around its `MaterialApp`, so
/// that Analytika follows each screen, and the app as a whole, with no
/// code in the views.
///
/// Use it to learn what users actually see of a screen: which sections
/// they reach, how far they scroll, and where errors show up.
///
/// ```dart
/// runApp(AnalytikaRoot(child: MaterialApp.router(routerConfig: router)));
/// ```
///
/// On the screen on top, it follows:
///
/// - the sections: each widget inside a scrollable or a column that
///   carries a `ValueKey<String>`, a `Semantics` label or an
///   `AnalytikaName`, seen once half of it shows for a second;
/// - the depth of each scrollable, and the first scroll of the user;
/// - the keyboard of the system coming up;
/// - the snack bars shown and the errors appearing under text fields,
///   counted, never their text.
///
/// The navigator still needs an `AnalytikaNavigatorObserver` to tell which
/// screen is on top. It starts `AnalytikaApp` when it is stopped, and stops what it
/// started when it leaves the tree. It takes no option. It writes nothing
/// until the services called `Analytika.initialize()`, and nothing inside
/// an `AnalytikaIgnore` is measured.
///
/// It changes nothing in the layout or in the gestures of [child].
final class AnalytikaRoot extends StatefulWidget {
  /// The app.
  final Widget child;

  /// Follows the screens of the app [child].
  const AnalytikaRoot({required this.child, super.key});

  @override
  State<AnalytikaRoot> createState() => _AnalytikaRootState();
}

final class _AnalytikaRootState extends State<AnalytikaRoot> with WidgetsBindingObserver {
  final ScreenScanner _scanner = ScreenScanner();
  bool _isCaptureStarted = false;
  Timer? _scanTimer;
  Timer? _seenTimer;
  bool _isScanScheduled = false;
  DateTime? _lastScanAt;
  Route<Object?>? _scannedRoute;
  bool _isKeyboardUp = false;

  @override
  void initState() {
    super.initState();
    if (!AnalytikaApp.isRunning.value) {
      AnalytikaApp.start();
      _isCaptureStarted = true;
    }
    AnalytikaAppState.scans.addListener(_requestScan);
    WidgetsBinding.instance
      ..addObserver(this)
      ..addTimingsCallback(_onTimings);
    _isKeyboardUp = _keyboardIsUp();
    _requestScan();
  }

  @override
  void dispose() {
    _scanTimer?.cancel();
    _seenTimer?.cancel();
    AnalytikaAppState.scans.removeListener(_requestScan);
    WidgetsBinding.instance
      ..removeObserver(this)
      ..removeTimingsCallback(_onTimings);
    if (_isCaptureStarted) {
      AnalytikaApp.stop();
    }
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    final isUp = _keyboardIsUp();
    if (isUp && !_isKeyboardUp && AnalytikaAppState.isRunning.value) {
      AnalytikaRecording.keyboardShown();
    }
    _isKeyboardUp = isUp;
    _requestScan();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _requestScan();
    }
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<Notification>(onNotification: _onNotification, child: widget.child);

  bool _onNotification(Notification notification) {
    switch (notification) {
      case ScrollNotification():
        _onScroll(notification);
      case ScrollMetricsNotification() || SizeChangedLayoutNotification():
        _requestScan();
      default:
        return false;
    }
    return false;
  }

  void _onScroll(ScrollNotification notification) {
    final context = notification.context;
    final scrollable = context?.findAncestorStateOfType<ScrollableState>();
    final name = scrollable == null ? null : _scanner.nameOf(scrollable: scrollable, root: _routeRoot());
    if (name != null) {
      if (notification is ScrollStartNotification && notification.dragDetails != null) {
        AnalytikaAppState.interacted();
      }
      final metrics = notification.metrics;
      if (notification is ScrollUpdateNotification &&
          AnalytikaAppState.isRunning.value &&
          metrics.hasContentDimensions &&
          metrics.maxScrollExtent > metrics.minScrollExtent) {
        final percent =
            ((metrics.pixels - metrics.minScrollExtent) / (metrics.maxScrollExtent - metrics.minScrollExtent) * 100)
                .clamp(0, 100)
                .round();
        AnalytikaRecording.scrolledIn(scrollable: name, percent: percent, isVertical: metrics.axis == Axis.vertical);
      }
    }
    _requestScan();
  }

  void _onTimings(List<FrameTiming> timings) => _requestScan();

  /// Asks for a measure, at most once per scan interval.
  void _requestScan() {
    if (!mounted || _scanTimer != null || _isScanScheduled) return;
    final last = _lastScanAt;
    final interval = AnalytikaAppState.sections.scanInterval;
    final since = last == null ? interval : clock.now().difference(last);
    final delay = since >= interval ? Duration.zero : interval - since;
    _scanTimer = Timer(delay, _runScan);
  }

  /// Measures at the end of the next frame when one is coming, so that the
  /// layout is done, and now otherwise.
  void _runScan() {
    _scanTimer = null;
    if (!mounted) return;
    if (SchedulerBinding.instance.hasScheduledFrame) {
      _isScanScheduled = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _isScanScheduled = false;
        _scan();
      });
    } else {
      _scan();
    }
  }

  void _scan() {
    if (!mounted) return;
    final route = AnalytikaRecording.screen?.route;
    if (!identical(route, _scannedRoute)) {
      _scannedRoute = route;
      _scanner.reset();
    }
    if (!AnalytikaRecording.isScreenVisible) return;
    _lastScanAt = clock.now();
    final root = _routeRoot() ?? context as Element;
    final scan = _scanner.scan(
      root: root,
      visibleFraction: AnalytikaAppState.sections.visibleFraction,
      maxSections: AnalytikaAppState.sections.maxSections,
    );
    for (var i = 0; i < scan.snackBars; i++) {
      AnalytikaRecording.snackBarShown();
    }
    for (var i = 0; i < scan.fieldErrors; i++) {
      AnalytikaRecording.fieldErrorShown();
    }
    final untilNextSeen = AnalytikaAppState.measureSections(scan.visible);
    _seenTimer?.cancel();
    _seenTimer = untilNextSeen == null
        ? null
        : Timer(untilNextSeen, () {
            _seenTimer = null;
            _requestScan();
          });
  }

  /// The element of the content of the route on top, `null` when no
  /// observer told one.
  Element? _routeRoot() => switch (AnalytikaRecording.screen?.route) {
    final ModalRoute<Object?> route => route.subtreeContext as Element?,
    _ => null,
  };

  bool _keyboardIsUp() {
    final dispatcher = WidgetsBinding.instance.platformDispatcher;
    final view = firstViewOf(dispatcher);
    return view != null && view.viewInsets.bottom > 0;
  }
}
