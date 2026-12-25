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

import 'package:fiber_analytika/recording.dart';
import 'package:fiber_app_analytika/src/app_state.dart';
import 'package:fiber_app_analytika/src/capture/capture_runner.dart';
import 'package:fiber_app_analytika/src/model/tracked_arguments.dart';
import 'package:fiber_app_analytika/src/privacy/personal_data.dart';
import 'package:fiber_app_analytika/src/recording/analytika_recording.dart';
import 'package:fiber_app_analytika/src/screen/navigation/shown_screen.dart';
import 'package:flutter/widgets.dart';

/// Records each visit of a screen of a [Navigator], and each dialog,
/// bottom sheet or menu opened above it with how it was closed.
///
/// A [Navigator] needs its own observer, so a nested navigator gets a new
/// one. It works with the observers of `MaterialApp` and with the
/// `AppRouter` of `navigator`:
///
/// ```dart
/// MaterialApp(navigatorObservers: [AnalytikaNavigatorObserver()]);
/// AppRouter(observers: [AnalytikaNavigatorObserver()]);
/// ```
///
/// A screen is named by the `ScreenDescriber` given to
/// `AnalytikaApp.describer`, else by `RouteSettings.name`, or by the type
/// of its route when it has no name. The parameters the describer gives
/// are recorded with each visit, except a value that holds an email
/// address, a phone number or a token, and the personal data in a name is
/// replaced by `<redacted>`, as `AnalytikaApp.isRedactingPersonalData`
/// says. Its arguments are recorded only when they
/// implement `TrackedArguments`. Each time a screen comes on top, a new
/// visit starts: going back to a screen is a visit of its own, arrived by
/// `ScreenArrival.back`. A popup route, such as a dialog, does not start a
/// visit: the screen below stays on top.
///
/// The tap that opens a screen is recorded on the screen it was made on,
/// and the tap that closes a dialog tells how the dialog was closed.
final class AnalytikaNavigatorObserver extends NavigatorObserver {
  final List<Route<Object?>> _screens = [];
  final Map<Route<Object?>, Duration> _overlays = {};
  final ActiveClock _clock = ActiveClock(true);

  @override
  void didPush(Route<Object?> route, Route<Object?>? previousRoute) {
    final kind = OverlayKind.of(route);
    if (kind != null) {
      _overlays[route] = _clock.elapsed;
      AnalytikaRecording.overlayOpened();
      final name = _nameOf(route);
      scheduleMicrotask(() => _overlayOpened(name: name, kind: kind));
      return;
    }
    if (route is! ModalRoute<Object?>) return;
    _screens.add(route);
    _show(route: route, exit: ScreenExit.covered, arrival: ScreenArrival.push);
  }

  @override
  void didPop(Route<Object?> route, Route<Object?>? previousRoute) => _leave(route: route, exit: ScreenExit.back);

  @override
  void didRemove(Route<Object?> route, Route<Object?>? previousRoute) => _leave(route: route, exit: ScreenExit.removed);

  @override
  void didReplace({Route<Object?>? newRoute, Route<Object?>? oldRoute}) {
    if (oldRoute == null) return;
    final index = _screens.indexOf(oldRoute);
    if (index < 0 || newRoute is! ModalRoute<Object?> || OverlayKind.of(newRoute) != null) {
      _leave(route: oldRoute, exit: ScreenExit.removed);
      _enter(newRoute);
      return;
    }
    final isTopBefore = index == _screens.length - 1;
    _screens[index] = newRoute;
    if (isTopBefore) {
      _show(route: newRoute, exit: ScreenExit.replaced, arrival: ScreenArrival.replace);
    }
  }

  /// Takes [route], which replaced a route that was not a screen or that
  /// is not a screen itself: an overlay opens, and a screen starts a visit
  /// arrived by [ScreenArrival.replace].
  void _enter(Route<Object?>? route) {
    if (route == null) return;
    if (OverlayKind.of(route) != null || route is! ModalRoute<Object?>) {
      didPush(route, null);
      return;
    }
    _screens.add(route);
    _show(route: route, exit: ScreenExit.covered, arrival: ScreenArrival.replace);
  }

  void _leave({required Route<Object?> route, required ScreenExit exit}) {
    final openedAt = _overlays.remove(route);
    if (openedAt != null) {
      AnalytikaAppState.overlayClosed();
      final kind = OverlayKind.of(route);
      if (kind != null) {
        final name = _nameOf(route);
        final openFor = _clock.elapsed - openedAt;
        scheduleMicrotask(() => _overlayClosed(name: name, kind: kind, openFor: openFor));
      }
      return;
    }
    final index = _screens.indexOf(route);
    if (index < 0) return;
    final isTopBefore = index == _screens.length - 1;
    _screens.removeAt(index);
    if (!isTopBefore) return;
    _show(route: _screens.lastOrNull, exit: exit, arrival: ScreenArrival.back);
  }

  /// Shows [route], or no screen when it is `null`, to the analytics in a
  /// microtask: the capture must see the tap that caused it first, and the
  /// screens a push removes below it must be gone when its depth is read.
  void _show({required Route<Object?>? route, required ScreenExit exit, required ScreenArrival arrival}) =>
      scheduleMicrotask(
        () => AnalytikaAppState.showScreen(screen: route == null ? null : _shown(route), exit: exit, arrival: arrival),
      );

  /// The screen of [route], at its depth in the navigator, or on top when
  /// the navigator already let it go.
  ShownScreen _shown(Route<Object?> route) {
    final description = AnalytikaAppState.describer?.call(route.settings);
    return ShownScreen(
      name: _redacted(description?.name ?? _nameOf(route)),
      depth: switch (_screens.indexOf(route)) {
        < 0 => _screens.length + 1,
        final index => index + 1,
      },
      arguments: switch (route.settings.arguments) {
        final TrackedArguments arguments => arguments.analytikaJson,
        _ => null,
      },
      parameters: [
        for (final parameter in description?.parameters ?? const <ScreenParameter>[])
          if (_isRecorded(parameter)) parameter,
      ],
      route: route,
    );
  }

  /// Whether [parameter] may be recorded: its value holds no email
  /// address, phone number nor token, unless the app turned the redaction
  /// off.
  static bool _isRecorded(ScreenParameter parameter) => PersonalData.isRecordable(parameter.value);

  /// [name] with the personal data in it redacted, unless the app turned it
  /// off.
  static ScreenName _redacted(ScreenName name) => ScreenName(PersonalData.screenName(name.value));

  /// Records the opening of the overlay [name] of [kind], while the
  /// screens are captured.
  static void _overlayOpened({required ScreenName name, required OverlayKind kind}) {
    if (!AnalytikaAppState.isRunning.value) return;
    AnalytikaRecording.record(
      InteractionDraft(
        kind: InteractionKind.overlayOpened,
        target: AnalytikaTarget(label: name.value, source: TargetSource.type),
        detail: InteractionDetail(overlay: kind),
      ),
    );
  }

  /// Records the closing of the overlay [name] of [kind], open for
  /// [openFor], and how the last gesture the capture saw closed it, while
  /// the screens are captured.
  static void _overlayClosed({required ScreenName name, required OverlayKind kind, required Duration openFor}) {
    if (!AnalytikaAppState.isRunning.value) return;
    AnalytikaRecording.record(
      InteractionDraft(
        kind: InteractionKind.overlayClosed,
        target: AnalytikaTarget(label: name.value, source: TargetSource.type),
        amount: openFor.inMilliseconds,
        detail: InteractionDetail(overlay: kind, dismissal: CaptureRunner.dismissal()),
      ),
    );
  }

  static ScreenName _nameOf(Route<Object?> route) =>
      _redacted(ScreenName(route.settings.name ?? route.runtimeType.toString()));
}
