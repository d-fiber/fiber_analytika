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
import 'package:meta/meta.dart';

/// A section a visit showed: when it first showed, since when it shows
/// now, how long it showed, and when it counted as seen.
///
/// The times are read on the visible clock of the visit.
@internal
final class LiveSection {
  /// The name of the section.
  final SectionName name;

  /// When enough of it first showed.
  final Duration firstVisibleAt;

  /// Since when enough of it shows without a break, `null` while it does
  /// not.
  Duration? visibleSince;

  /// How long enough of it showed before [visibleSince].
  Duration shownTime = Duration.zero;

  /// When it counted as seen, `null` until then.
  Duration? seenAt;

  /// Its rank among the sections seen, `null` until it is seen.
  int? order;

  /// The section [name], first shown at [firstVisibleAt].
  LiveSection({required this.name, required this.firstVisibleAt}) : visibleSince = firstVisibleAt;

  /// How long enough of it showed up to [now].
  Duration visibleTimeAt(Duration now) {
    final since = visibleSince;
    return since == null ? shownTime : shownTime + (now - since);
  }

  /// Ends its showing at [now].
  void hide(Duration now) {
    final since = visibleSince;
    if (since != null) {
      shownTime += now - since;
      visibleSince = null;
    }
  }
}
