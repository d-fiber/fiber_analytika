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

import 'package:fiber_services_analytika/testing.dart';
import 'package:sqlite3/sqlite3.dart';

/// The database of the test running, kept so that a test can break it.
late Database readDatabase;

/// Starts the analytics on a database in memory.
Future<void> startRecording() async {
  readDatabase = sqlite3.openInMemory();
  await startAnalytikaForTest(database: readDatabase);
}

/// Lets the microtasks and timers that are due run, so that the streams
/// read again.
Future<void> settle() => Future<void>.delayed(Duration.zero);

/// What a stream gave: its values, its errors, and whether it closed.
final class Heard<T> {
  /// The values, in their order.
  final List<T> values = [];

  /// The errors, in their order.
  final List<Object> errors = [];

  /// Whether the stream closed.
  bool isDone = false;
  late final StreamSubscription<T> _subscription;

  /// Listens to [stream] until [cancel].
  Heard(Stream<T> stream) {
    _subscription = stream.listen(values.add, onError: errors.add, onDone: () => isDone = true);
  }

  /// Stops listening.
  Future<void> cancel() => _subscription.cancel();
}
