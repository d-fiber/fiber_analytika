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

/// A part of the analytics that a write changes and a read depends on, so
/// that a stream reads again only after a write to what it reads.
enum AnalytikaTable {
  /// The sessions.
  sessions,

  /// The visits of screens, with their sections and scrolls.
  visits,

  /// The interactions.
  interactions,

  /// The custom events, and the first time of each name.
  events,

  /// The settings: the first launch, the count of sessions, the retention.
  settings,

  /// The runs and their changes.
  runs,

  /// The order of the screens of each session and how each visit ended,
  /// which changes when a visit starts or ends, not with its counters: the
  /// journeys and the exits read it.
  paths;

  /// The bit of this part in a [AnalytikaTableSet] mask.
  int get bit => 1 << index;
}

/// A set of [AnalytikaTable]s as a mask of their bits, which a burst of
/// writes adds to without allocating.
extension type const AnalytikaTableSet(int mask) {
  /// No part.
  static const AnalytikaTableSet none = AnalytikaTableSet(0);

  /// The set of [tables].
  factory AnalytikaTableSet.of(Iterable<AnalytikaTable> tables) =>
      AnalytikaTableSet(tables.fold(0, (mask, table) => mask | table.bit));

  /// Whether this set and [other] share a part.
  bool overlaps(AnalytikaTableSet other) => mask & other.mask != 0;

  /// This set with [table].
  AnalytikaTableSet plus(AnalytikaTable table) => AnalytikaTableSet(mask | table.bit);

  /// Whether the set is empty.
  bool get isEmpty => mask == 0;
}
