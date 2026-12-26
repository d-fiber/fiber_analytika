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

/// How often one section of a screen was seen over the visits of the
/// screen.
@immutable
final class SectionStats with Parity {
  /// The section.
  final SectionName section;

  /// How many visits its screen had.
  final int visits;

  /// How many of them showed enough of it at least once.
  final int shownVisits;

  /// How many of them saw it: enough of it shown for long enough.
  final int seenVisits;

  /// How long enough of it was shown, over every visit.
  final Duration visibleTime;

  /// The average visible time of the screen before it was seen, over the
  /// visits that saw it.
  final Duration? averageTimeToSeen;

  /// Its average rank among the sections seen in a visit, from 1.
  final double? averageOrder;

  /// The statistics of [section] over [visits] visits of its screen.
  const SectionStats({
    required this.section,
    required this.visits,
    required this.shownVisits,
    required this.seenVisits,
    required this.visibleTime,
    this.averageTimeToSeen,
    this.averageOrder,
  });

  /// The share of the visits of the screen that saw it, from 0 to 1.
  double get seenRate => visits == 0 ? 0 : seenVisits / visits;

  /// The average time enough of it was shown per visit that showed it.
  Duration? get averageVisibleTime =>
      shownVisits == 0 ? null : Duration(microseconds: visibleTime.inMicroseconds ~/ shownVisits);

  @override
  void props(ParityProps props) => props
    ..value(name: 'section', value: section)
    ..value(name: 'visits', value: visits)
    ..value(name: 'shownVisits', value: shownVisits)
    ..value(name: 'seenVisits', value: seenVisits)
    ..value(name: 'visibleTime', value: visibleTime)
    ..value(name: 'averageTimeToSeen', value: averageTimeToSeen)
    ..value(name: 'averageOrder', value: averageOrder);
}
