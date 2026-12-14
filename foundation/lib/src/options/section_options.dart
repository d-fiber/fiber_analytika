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

/// When a section of a screen counts as seen, and how often
/// `AnalytikaRoot` measures the sections.
///
/// A section is seen once at least [visibleFraction] of its area stays
/// visible for [seenAfter] without a break, the screen visible all along.
///
/// ```dart
/// const options = SectionOptions(seenAfter: Duration(milliseconds: 500));
/// options.visibleFraction; // 0.5
/// ```
@immutable
final class SectionOptions {
  /// The share of its area a section shows to count as visible when
  /// [visibleFraction] is left out: half of it.
  static const double defaultVisibleFraction = 0.5;

  /// How long a section stays visible to count as seen when [seenAfter] is
  /// left out: one second, long enough to be read rather than scrolled
  /// past.
  static const Duration defaultSeenAfter = Duration(seconds: 1);

  /// The shortest time between two measures when [scanInterval] is left
  /// out: 100 milliseconds, so that a scroll at 60 frames per second is
  /// measured on one frame out of six.
  static const Duration defaultScanInterval = Duration(milliseconds: 100);

  /// How many sections of a screen are followed when [maxSections] is left
  /// out.
  static const int defaultMaxSections = 200;

  /// The share of its area a section shows to count as visible, the
  /// limit included.
  final double visibleFraction;

  /// How long a section stays visible, without a break, to count as seen,
  /// the limit included.
  final Duration seenAfter;

  /// The shortest time between two measures of the sections.
  final Duration scanInterval;

  /// How many sections of a screen are followed, the first ones found from
  /// the top of the screen: the others are left out.
  final int maxSections;

  /// The rule of the sections, each value left out set to its default.
  const SectionOptions({
    this.visibleFraction = defaultVisibleFraction,
    this.seenAfter = defaultSeenAfter,
    this.scanInterval = defaultScanInterval,
    this.maxSections = defaultMaxSections,
  }) : assert(
         visibleFraction > 0 && visibleFraction <= 1,
         'visibleFraction is a share of the area, above 0 and at most 1.',
       );
}
