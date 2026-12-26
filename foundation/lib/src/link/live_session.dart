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

import 'package:fiber_analytika/src/model/screen_name.dart';
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/time/active_clock.dart';

/// The session being recorded: its row, its active time, and what its
/// visits count.
///
/// The services start and end it; the app opens the visits of its screens
/// in it, so both sides hold the same one through `AnalytikaLink.session`.
///
/// ```dart
/// final session = LiveSession(
///   id: id,
///   startedAt: now,
///   isLaunch: true,
///   isForeground: true,
/// );
/// AnalytikaLink.startSession(session: session, arrival: ScreenArrival.push, now: now);
/// ```
final class LiveSession {
  /// How many steps of a replay are written at most, the earliest kept.
  static const int replayLimit = 10000;

  /// The steps of depth, in percent, a replay keeps of a scroll: a
  /// scrollable adds a step each time it goes this much deeper.
  static const int replayScrollStep = 10;

  /// The id of its row.
  final SessionId id;

  /// When it started, in UTC.
  final DateTime startedAt;

  /// Whether it started with the launch of the app, so that the time to
  /// the first frame is its own.
  final bool isLaunch;

  /// The time it was in the foreground.
  final ActiveClock clock;

  /// How many visits of screens it had.
  int visits = 0;
  int _replaySteps = 0;
  final List<ScreenName> _lastScreens = [];

  /// The session of the row [id], started at [startedAt].
  LiveSession({required this.id, required this.startedAt, required this.isLaunch, required bool isForeground})
    : clock = ActiveClock(isForeground);

  /// Counts one more step of its replay written to the table of the
  /// replays, and returns whether it may be written: no more than
  /// [replayLimit] are, the replay giving the earliest ones.
  bool takeReplayStep() {
    if (_replaySteps >= replayLimit) return false;
    _replaySteps++;
    return true;
  }

  /// Keeps [screen] as the screen of its latest visit, and returns whether
  /// that visit closes a ping-pong loop: the last four screens, this one
  /// included, are `A`, `B`, `A`, `B` with `A` other than `B`.
  bool visitClosesPingPong(ScreenName screen) {
    final last = _lastScreens;
    final isPingPong = last.length == 3 && last[1] == screen && last[0] == last[2] && last[2] != screen;
    last.add(screen);
    if (last.length > 3) {
      last.removeAt(0);
    }
    return isPingPong;
  }
}
