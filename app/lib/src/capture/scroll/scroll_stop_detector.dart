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

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Tells whether a pointer that went down stopped a list that was still
/// scrolling, so that the press is not taken for a tap on the row under
/// it, which never sees it.
@internal
final class ScrollStopDetector {
  final Map<ValueListenable<bool>, VoidCallback> _followed = Map.identity();
  bool _isStopped = false;

  /// Whether a list followed was stopped since the last call, which forgets
  /// it.
  bool takeStop() {
    final isStopped = _isStopped;
    _isStopped = false;
    return isStopped;
  }

  /// Follows the lists of [path], the elements from the top of the app
  /// down to the widget touched, in place of the lists followed so far.
  void follow(List<Element> path) {
    stop();
    for (final element in path) {
      if (element is! StatefulElement) continue;
      final state = element.state;
      if (state is ScrollableState) {
        _followList(state.position.isScrollingNotifier);
      }
    }
  }

  /// Stops following the lists, which may already be disposed.
  void stop() {
    for (final MapEntry(key: isScrolling, value: onChange) in _followed.entries) {
      isScrolling.removeListener(onChange);
    }
    _followed.clear();
    _isStopped = false;
  }

  void _followList(ValueListenable<bool> isScrolling) {
    void onChange() {
      if (!isScrolling.value && SchedulerBinding.instance.schedulerPhase == SchedulerPhase.idle) {
        _isStopped = true;
      }
    }

    _followed[isScrolling] = onChange;
    isScrolling.addListener(onChange);
  }
}
