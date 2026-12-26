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
import 'package:flutter/foundation.dart';

/// A sequence of screens visited in a row, and how often the sessions
/// went through it.
///
/// The screens come from the order of the visits of each session, a screen
/// visited twice in a row counted once, so that a reload or a resume of the
/// same screen does not break a journey.
@immutable
final class Journey with Parity {
  /// The screens of the journey, in the order they were visited.
  final List<ScreenName> steps;

  /// How many sessions went through the journey at least once.
  final int sessions;

  /// How many times the journey was gone through, a session counted as
  /// often as it went through it.
  final int occurrences;

  /// [sessions] out of the sessions that visited at least one screen, from
  /// 0 to 1.
  final double share;

  /// The journey through [steps], seen in [sessions] sessions,
  /// [occurrences] times in all.
  const Journey({required this.steps, required this.sessions, required this.occurrences, required this.share});

  @override
  void props(ParityProps props) => props
    ..value(name: 'steps', value: steps)
    ..value(name: 'sessions', value: sessions)
    ..value(name: 'occurrences', value: occurrences)
    ..value(name: 'share', value: share);
}
