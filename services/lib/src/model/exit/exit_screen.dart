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

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:fiber_services_analytika/src/model/exit/session_ending.dart';
import 'package:flutter/foundation.dart';

/// A screen sessions ended on for good, as `Analytika.reports.exits`
/// gives it.
@immutable
final class ExitScreen with Parity {
  /// The screen.
  final ScreenName screen;

  /// How many ended sessions had it as their last screen.
  final int sessions;

  /// [sessions] out of the ended sessions that visited a screen, from 0 to
  /// 1.
  final double share;

  /// How many of [sessions] ended each way.
  final Map<SessionEnding, int> endings;

  /// [screen], the last screen of [sessions] sessions.
  const ExitScreen({required this.screen, required this.sessions, required this.share, required this.endings});

  @override
  void props(ParityProps props) => props
    ..value(name: 'screen', value: screen)
    ..value(name: 'sessions', value: sessions)
    ..value(name: 'share', value: share)
    ..value(name: 'endings', value: endings);
}
