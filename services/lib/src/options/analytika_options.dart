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

import 'dart:developer' as developer;

import 'package:fiber_services_analytika/src/error/analytika_exception.dart';
import 'package:flutter/foundation.dart';

/// How Analytika keeps the analytics, 30 days at most, as `startAnalytikaForTest` takes
/// them: `Analytika.initialize()` takes the same values one by one.
///
/// What the app records on its screens takes no option: it records all it
/// can.
///
/// ```dart
/// await startAnalytikaForTest(
///   options: const AnalytikaOptions(
///     retentionDays: 14,
///     sessionTimeout: Duration(minutes: 10),
///   ),
/// );
/// ```
@immutable
final class AnalytikaOptions {
  /// The most days the sessions may be kept: 30.
  ///
  /// The analytics are kept on the device, so no session stays longer,
  /// whatever [retentionDays] says.
  static const int maxRetentionDays = 30;

  /// How many days of sessions are kept when [retentionDays] is left out:
  /// the [maxRetentionDays] of 30.
  static const int defaultRetentionDays = maxRetentionDays;

  /// How long the app may stay in the background when [sessionTimeout] is
  /// left out.
  static const Duration defaultSessionTimeout = Duration(minutes: 30);

  /// How many days the analytics are kept, from 1 to [maxRetentionDays]:
  /// at each start of the analytics, then about once a day when a new
  /// session starts, the older sessions are deleted with their screens,
  /// interactions, events and uses of the features, and so are the older
  /// runs and days of use. Only the first launch, the first version, the
  /// count of sessions and the retention milestones outlive it.
  ///
  /// A higher number is cut down to [maxRetentionDays]: the analytics
  /// still start, keep the sessions for 30 days and log a warning.
  final int retentionDays;

  /// How long the app may stay in the background before its return starts
  /// a new session, more than zero.
  final Duration sessionTimeout;

  /// The options of an app, each one left out set to its default.
  const AnalytikaOptions({this.retentionDays = defaultRetentionDays, this.sessionTimeout = defaultSessionTimeout});

  /// Whether [retentionDays] is above [maxRetentionDays], and so cut down
  /// to it.
  bool get isRetentionCapped => retentionDays > maxRetentionDays;

  /// How many days the sessions are really kept: [retentionDays], at most
  /// [maxRetentionDays].
  int get retainedDays => isRetentionCapped ? maxRetentionDays : retentionDays;

  /// How long the sessions are really kept: [retainedDays] days.
  Duration get retention => Duration(days: retainedDays);

  /// Throws an [AnalytikaException] of code `invalidOptions` when
  /// [retentionDays] is below 1 or [sessionTimeout] is not positive, and
  /// logs a warning when [retentionDays] is cut down to
  /// [maxRetentionDays].
  @internal
  void check() {
    if (retentionDays < 1) {
      throw AnalytikaException.invalidOptions(
        'retentionDays is $retentionDays, but the sessions have to be kept '
        'for some time: give 1 or more, such as 30.',
      );
    }
    if (sessionTimeout <= Duration.zero) {
      throw AnalytikaException.invalidOptions(
        'sessionTimeout is $sessionTimeout, but a session has to survive a '
        'short trip to the background: give a positive duration, such as '
        'Duration(minutes: 30).',
      );
    }
    if (isRetentionCapped) {
      developer.log(
        'retentionDays is $retentionDays, more than the $maxRetentionDays days the analytics may be kept: '
        'they are kept for $maxRetentionDays days.',
        name: 'analytika',
        level: 900,
      );
    }
  }
}
