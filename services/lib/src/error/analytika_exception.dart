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

import 'package:fiber_services_analytika/src/error/analytika_error_code.dart';
import 'package:meta/meta.dart';

/// Why a call of Analytika failed: the only exception Analytika throws.
///
/// [code] tells the case, [message] says what happened and what to do, and
/// [cause] keeps what failed below Analytika, to diagnose it. When
/// `Analytika.initialize()` throws one, what was captured waits in memory
/// and a later call tries again.
///
/// ```dart
/// try {
///   Analytika.sessions.all.delete();
/// } on AnalytikaException catch (failure) {
///   debugPrint(failure.message);
/// }
/// ```
final class AnalytikaException implements Exception {
  /// What went wrong.
  final AnalytikaErrorCode code;

  /// What happened, and what to do about it.
  final String message;

  /// What failed below Analytika, `null` for a mistake in the use of
  /// Analytika.
  final Object? cause;

  /// Where [cause] was thrown, `null` without a [cause].
  final StackTrace? causeStackTrace;

  const AnalytikaException._({required this.code, required this.message, this.cause, this.causeStackTrace});

  /// The exception of a call before `Analytika.initialize()`, or after
  /// `Analytika.dispose()`.
  @internal
  const AnalytikaException.notInitialized()
    : this._(
        code: AnalytikaErrorCode.notInitialized,
        message:
            'Analytika is not initialized: await Analytika.initialize() in main '
            'before runApp.',
      );

  /// The exception of options that cannot record, because of [problem].
  @internal
  AnalytikaException.invalidOptions(String problem) : this._(code: AnalytikaErrorCode.invalidOptions, message: problem);

  /// The exception of the event of type [event], whose name is empty or
  /// blank.
  @internal
  AnalytikaException.emptyEventName(Type event)
    : this._(
        code: AnalytikaErrorCode.emptyEventName,
        message:
            'The event $event has an empty name: declare it with @Track in an '
            '@Analytics group, which names it after the group and the method.',
      );

  /// The exception of the event of type [event], too large to be kept
  /// because of [problem].
  @internal
  AnalytikaException.eventTooLarge({required Type event, required String problem})
    : this._(code: AnalytikaErrorCode.eventTooLarge, message: 'The event $event is too large to be kept: $problem.');

  /// The exception of a read whose query cannot run, because of [problem].
  @internal
  AnalytikaException.invalidQuery(String problem)
    : this._(code: AnalytikaErrorCode.invalidQuery, message: 'This read of Analytika cannot run: $problem');

  /// The exception of a file of analytics written where there is no file
  /// system, as in a browser.
  @internal
  const AnalytikaException.noFileSystem()
    : this._(
        code: AnalytikaErrorCode.noFileSystem,
        message:
            'This platform has no file system to write the analytics to: share '
            'the JSON of Analytika.share.toJson() instead, as a download in a '
            'browser.',
      );

  /// The exception of a sender that threw [cause] at [causeStackTrace].
  @internal
  const AnalytikaException.sendFailed({required Object cause, required StackTrace causeStackTrace})
    : this._(
        code: AnalytikaErrorCode.sendFailed,
        message:
            'The AnalytikaSender of the app threw while it sent the analytics. '
            'Its cause tells why; a later call sends them again.',
        cause: cause,
        causeStackTrace: causeStackTrace,
      );

  /// The exception of an app built without the encryption of its
  /// database, for [cause] thrown at [causeStackTrace].
  @internal
  const AnalytikaException.notEncrypted({required Object cause, required StackTrace causeStackTrace})
    : this._(
        code: AnalytikaErrorCode.notEncrypted,
        message:
            'This app cannot encrypt its analytics. Add this to the pubspec.yaml '
            'of the app, then rebuild it:\n'
            '\n'
            'hooks:\n'
            '  user_defines:\n'
            '    sqlite3:\n'
            '      source: sqlite3mc\n',
        cause: cause,
        causeStackTrace: causeStackTrace,
      );

  /// The exception of a key store that refused the key, for [cause] thrown
  /// at [causeStackTrace].
  @internal
  const AnalytikaException.keyUnavailable({required Object cause, required StackTrace causeStackTrace})
    : this._(
        code: AnalytikaErrorCode.keyUnavailable,
        message:
            'The system refused the key that protects the analytics, so they '
            'cannot be opened on this launch. On Linux, install libsecret and '
            'run a keyring. What was captured waits in memory for the next try.',
        cause: cause,
        causeStackTrace: causeStackTrace,
      );

  /// The exception of a database written by a newer version of the app,
  /// for [cause] thrown at [causeStackTrace].
  @internal
  const AnalytikaException.newerVersion({required Object cause, required StackTrace causeStackTrace})
    : this._(
        code: AnalytikaErrorCode.newerVersion,
        message:
            'The analytics on this device were written by a newer version of the '
            'app, which this version cannot read. Install the newer version '
            'again, or clear the data of the app.',
        cause: cause,
        causeStackTrace: causeStackTrace,
      );

  /// The exception of analytics that could not [action], for [cause]
  /// thrown at [causeStackTrace].
  @internal
  AnalytikaException.unavailable({required String action, required Object cause, required StackTrace causeStackTrace})
    : this._(
        code: AnalytikaErrorCode.unavailable,
        message:
            'The analytics could not $action on this device. A later call tries '
            'again.',
        cause: cause,
        causeStackTrace: causeStackTrace,
      );

  @override
  String toString() => 'AnalytikaException(${code.name}): $message';
}
