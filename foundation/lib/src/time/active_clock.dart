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

import 'package:clock/clock.dart';

/// A count of time that runs and pauses, such as the time something was
/// in use with the app in the foreground.
///
/// It reads the time from the `package:clock` of the zone it was made in,
/// so a widget test moves it with `tester.pump`. It adds up only the time
/// that went forward between two readings: a clock of the device moved
/// back, by the user or by a time server, never makes it go back nor
/// negative, and only the time between the last reading and the move is
/// lost.
///
/// ```dart
/// final visible = ActiveClock(true);
/// visible.pause();
/// visible.elapsed; // the time it ran before the pause
/// ```
final class ActiveClock {
  /// The clock of the zone it was made in, read for its whole life.
  final Clock _source;
  Duration _counted = Duration.zero;
  DateTime? _since;

  /// A clock that starts running at once when [isRunning] is `true`.
  ActiveClock(bool isRunning) : _source = clock {
    if (isRunning) {
      _since = _source.now();
    }
  }

  /// The time counted so far.
  Duration get elapsed {
    _count();
    return _counted;
  }

  /// Starts counting again, after [pause]. Does nothing while running.
  void resume() => _since ??= _source.now();

  /// Stops counting, until [resume].
  void pause() {
    _count();
    _since = null;
  }

  void _count() {
    final since = _since;
    if (since == null) return;
    final now = _source.now();
    final step = now.difference(since);
    if (step > Duration.zero) {
      _counted += step;
    }
    _since = now;
  }
}
