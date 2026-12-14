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

/// What the visits of one screen add up to, as `VisitSql.totals` reads
/// it in one statement.
final class ScreenTotals {
  /// How many visits.
  final int visits;

  /// How long they were visible.
  final Duration visibleTime;

  /// The taps on them.
  final int taps;

  /// The taps that hit nothing.
  final int deadTaps;

  /// The bursts of angry taps.
  final int rageTaps;

  /// The snack bars shown.
  final int snackBars;

  /// The errors shown under text fields.
  final int fieldErrors;

  /// The sections seen.
  final int sectionsSeen;

  /// How deep they were scrolled on average, in percent.
  final double? averageScroll;

  /// The average time to their first interaction.
  final Duration? averageFirstInteraction;

  /// The totals of the visits of a screen.
  const ScreenTotals({
    required this.visits,
    required this.visibleTime,
    required this.taps,
    required this.deadTaps,
    required this.rageTaps,
    required this.snackBars,
    required this.fieldErrors,
    required this.sectionsSeen,
    required this.averageScroll,
    required this.averageFirstInteraction,
  });
}
