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

/// How a section of a screen was shown during one visit.
///
/// The times count the time the screen was visible: on top, the app in
/// the foreground, and no dialog or sheet over it.
@immutable
final class SectionVisit with Parity {
  /// The section.
  final SectionName section;

  /// When enough of it first showed, counted from the start of the visit.
  final Duration firstVisibleAt;

  /// When it counted as seen, enough of it shown for long enough, `null`
  /// when it never did.
  final Duration? seenAt;

  /// How long enough of it was shown during the visit.
  final Duration visibleTime;

  /// Its rank among the sections seen during the visit, from 1, `null`
  /// when it was never seen.
  final int? order;

  /// The section [section] as one visit showed it.
  const SectionVisit({
    required this.section,
    required this.firstVisibleAt,
    required this.visibleTime,
    this.seenAt,
    this.order,
  });

  /// Whether it counted as seen.
  bool get isSeen => seenAt != null;

  /// The section as JSON.
  Map<String, Object?> toJson() => withoutNulls({
    'section': section.value,
    'firstVisibleMs': firstVisibleAt.inMilliseconds,
    'seenMs': seenAt?.inMilliseconds,
    'visibleMs': visibleTime.inMilliseconds,
    'order': order,
  });

  @override
  void props(ParityProps props) => props
    ..value(name: 'section', value: section)
    ..value(name: 'firstVisibleAt', value: firstVisibleAt)
    ..value(name: 'seenAt', value: seenAt)
    ..value(name: 'visibleTime', value: visibleTime)
    ..value(name: 'order', value: order);
}
