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

import 'package:fiber_analytika/recording.dart';
import 'package:fiber_app_analytika/src/screen/section/live_section.dart';
import 'package:meta/meta.dart';

/// The sections of the visit on top, as the measures of `AnalytikaRoot`
/// found them, and the rule that makes one seen.
///
/// A section is seen once it showed enough for the time the rule gives
/// without a break: a measure that finds it hidden, or a screen covered or sent to
/// the background, starts its count again.
@internal
final class LiveSections {
  final Map<SectionName, LiveSection> _sections = {};
  int _seenCount = 0;

  /// The sections shown so far, in the order they first showed.
  Iterable<LiveSection> get all => _sections.values;

  /// Takes [visible] as the sections showing enough at [now], at most
  /// [maxSections] of them followed, and returns those that became seen,
  /// shown for [seenAfter].
  List<LiveSection> measure({
    required Set<SectionName> visible,
    required Duration now,
    required Duration seenAfter,
    required int maxSections,
  }) {
    for (final section in _sections.values) {
      if (!visible.contains(section.name)) {
        section.hide(now);
      }
    }
    for (final name in visible) {
      final known = _sections[name];
      if (known == null) {
        if (_sections.length < maxSections) {
          _sections[name] = LiveSection(name: name, firstVisibleAt: now);
        }
      } else {
        known.visibleSince ??= now;
      }
    }
    return check(now: now, seenAfter: seenAfter);
  }

  /// Returns the sections that became seen at [now], shown without a break
  /// for [seenAfter].
  List<LiveSection> check({required Duration now, required Duration seenAfter}) {
    final seen = <LiveSection>[];
    for (final section in _sections.values) {
      final since = section.visibleSince;
      if (section.seenAt != null || since == null || now - since < seenAfter) {
        continue;
      }
      section
        ..seenAt = since + seenAfter
        ..order = ++_seenCount;
      seen.add(section);
    }
    return seen;
  }

  /// How long until the next section can become seen, `null` when none is
  /// on its way.
  Duration? untilNextSeen({required Duration now, required Duration seenAfter}) {
    Duration? next;
    for (final section in _sections.values) {
      final since = section.visibleSince;
      if (section.seenAt != null || since == null) continue;
      final left = since + seenAfter - now;
      if (next == null || left < next) {
        next = left;
      }
    }
    return next;
  }

  /// Hides every section at [now], as when the screen stops being visible.
  void hideAll(Duration now) {
    for (final section in _sections.values) {
      section.hide(now);
    }
  }
}
