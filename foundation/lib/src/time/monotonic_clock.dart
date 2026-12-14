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

/// The time of the analytics, in UTC, which never goes back while they
/// run.
///
/// Without it, a clock of the device moved back by hand would give a
/// visit that ends before it starts, or a negative time since the
/// previous session. After the clock moved back, the times go on from the
/// latest one given, keeping their gaps.
///
/// ```dart
/// final time = MonotonicClock();
/// final start = time.now();
/// // The user sets the clock of the device one hour back.
/// time.now(); // still after start
/// ```
final class MonotonicClock {
  DateTime? _latest;
  Duration _shift = Duration.zero;

  /// The time now, in UTC, never before the one given last.
  DateTime now() {
    final now = clock.now().toUtc().add(_shift);
    final latest = _latest;
    if (latest != null && now.isBefore(latest)) {
      _shift += latest.difference(now);
      return latest;
    }
    _latest = now;
    return now;
  }
}
