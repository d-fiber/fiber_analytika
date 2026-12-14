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

import 'package:fiber_app_analytika/src/recording/analytika_recording.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// Follows the vertical list the user last touched, and gives its deepest
/// scroll to the visit on top, without any widget around the app.
///
/// A list stays followed until another one is touched, so the scroll that
/// goes on after the finger left is counted too.
@internal
final class ScrollFollower {
  ScrollPosition? _position;

  /// Follows the nearest vertical [Scrollable] of [path], the elements
  /// from the top of the app down to the widget touched. Does nothing
  /// when [path] holds none.
  void follow(List<Element> path) {
    final position = _verticalPositionIn(path);
    if (position == null || identical(position, _position)) return;
    stop();
    _position = position..addListener(_onScroll);
  }

  /// Stops following the list, which may already be disposed.
  void stop() {
    _position?.removeListener(_onScroll);
    _position = null;
  }

  void _onScroll() {
    final position = _position;
    if (position == null || !position.hasContentDimensions || position.maxScrollExtent <= position.minScrollExtent) {
      return;
    }
    final percent =
        ((position.pixels - position.minScrollExtent) / (position.maxScrollExtent - position.minScrollExtent) * 100)
            .clamp(0, 100)
            .round();
    AnalytikaRecording.scrolled(percent);
  }

  static ScrollPosition? _verticalPositionIn(List<Element> path) {
    for (var i = path.length - 1; i >= 0; i--) {
      final element = path[i];
      if (element is! StatefulElement) continue;
      final state = element.state;
      if (state is ScrollableState && state.position.axis == Axis.vertical) {
        return state.position;
      }
    }
    return null;
  }
}
