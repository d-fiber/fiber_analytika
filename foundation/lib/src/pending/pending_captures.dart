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

/// The captures made before the analytics could write them, the oldest
/// dropped past [limit], so that analytics that never open cost a bounded
/// memory.
///
/// Both sides keep one: the app for the interactions captured before a
/// session takes them, the services for the events tracked before
/// `Analytika.initialize()`.
///
/// ```dart
/// final pending = PendingCaptures<InteractionDraft>(500)..add(draft);
/// for (final kept in pending.drain()) {
///   write(kept);
/// }
/// ```
final class PendingCaptures<T> {
  /// How many captures are kept.
  final int limit;
  final List<T> _captures = [];
  int _first = 0;

  /// An empty buffer of at most [limit] captures.
  PendingCaptures(this.limit) : assert(limit > 0, 'The buffer keeps at least one capture.');

  /// Keeps [capture], dropping the oldest one when [limit] is reached.
  void add(T capture) {
    if (_captures.length < limit) {
      _captures.add(capture);
      return;
    }
    _captures[_first] = capture;
    _first = (_first + 1) % limit;
  }

  /// The captures kept, the oldest first, and empties the buffer.
  List<T> drain() {
    final drained = [..._captures.skip(_first), ..._captures.take(_first)];
    clear();
    return drained;
  }

  /// Drops every capture.
  void clear() {
    _captures.clear();
    _first = 0;
  }
}
