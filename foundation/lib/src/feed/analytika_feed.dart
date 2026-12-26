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

import 'dart:async';

import 'package:fiber_analytika/src/feed/analytika_table.dart';
import 'package:fiber_analytika/src/feed/feed_listener.dart';

/// Tells its listeners which parts of the analytics were written, once per
/// burst: the writes made in one turn of the event loop reach them in one
/// microtask, so that a burst of taps is read again once.
///
/// It does nothing while no one listens, so a write without a stream costs
/// one check.
final class AnalytikaFeed {
  final Set<FeedListener> _listeners = {};
  AnalytikaTableSet _pending = AnalytikaTableSet.none;
  bool _isClosed = false;

  /// Whether the analytics of this feed were disposed: a stream listened
  /// to after that ends at once.
  bool get isClosed => _isClosed;

  /// Adds [listener], until [remove] or [close].
  void add(FeedListener listener) => _listeners.add(listener);

  /// Removes [listener], which hears nothing more.
  void remove(FeedListener listener) => _listeners.remove(listener);

  /// Tells that [table] was written.
  void changed(AnalytikaTable table) {
    if (_isClosed || _listeners.isEmpty) return;
    if (_pending.isEmpty) {
      scheduleMicrotask(_flush);
    }
    _pending = _pending.plus(table);
  }

  /// Tells that rows were deleted across the parts, so that every part is
  /// read again.
  ///
  /// ```dart
  /// daos.purge.sessions(keep: null).delete();
  /// feed.deleted();
  /// ```
  void deleted() => AnalytikaTable.values.forEach(changed);

  /// Closes every listener, and tells nothing more.
  void close() {
    _isClosed = true;
    _pending = AnalytikaTableSet.none;
    final listeners = [..._listeners];
    _listeners.clear();
    for (final listener in listeners) {
      listener.close();
    }
  }

  void _flush() {
    final changed = _pending;
    _pending = AnalytikaTableSet.none;
    if (changed.isEmpty || _isClosed) return;
    for (final listener in [..._listeners]) {
      listener.changed(changed);
    }
  }
}
