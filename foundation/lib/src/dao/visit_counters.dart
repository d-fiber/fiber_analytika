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

import 'package:fiber_analytika/src/stored/visit_id.dart';

/// The counters of a visit of a screen as `analytika_screen_visits` keeps
/// them, read by `VisitDao.writeCounters`.
///
/// The visit on top writes its counters at the pace of the fingers, so
/// the DAO reads them through this interface, which the visit in memory
/// implements, rather than from a copy made for each write.
abstract interface class VisitCounters {
  /// The visit the counters belong to.
  VisitId get id;

  /// How long the screen was on top with the app in the foreground.
  Duration get activeTime;

  /// How long the screen was visible: on top, in the foreground, and no
  /// dialog, sheet or menu over it.
  Duration get visibleTime;

  /// The time from the push to the first frame, `null` until measured.
  Duration? get firstFrame;

  /// The deepest scroll of a vertical list, from 0 to 100, `null` without
  /// one.
  int? get maxScrollPercent;

  /// The visible time before the first interaction, `null` until there is
  /// one.
  Duration? get firstInteraction;

  /// The frames drawn.
  int get frames;

  /// The frames over the budget.
  int get jankyFrames;

  /// The frames over the budget while the screen was visible.
  int get slowFrames;

  /// The longest frame, `null` before the first one.
  Duration? get worstFrame;

  /// The taps, double taps and long presses.
  int get taps;

  /// The taps that hit nothing.
  int get deadTaps;

  /// The bursts of angry taps.
  int get rageTaps;

  /// The times a text field got the focus.
  int get fieldsFocused;

  /// The times the keyboard came up.
  int get keyboardShows;

  /// The snack bars shown.
  int get snackBars;

  /// The errors shown under text fields.
  int get fieldErrors;

  /// The sections that became seen.
  int get sectionsSeen;

  /// The errors the app reported on the screen.
  int get errorsShown;

  /// The time from the arrival to the end of the first frame of the first
  /// run of smooth frames, `null` until there is one.
  Duration? get stableRender;
}
