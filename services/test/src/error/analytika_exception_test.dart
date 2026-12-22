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

import 'dart:io';

import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:fiber_services_analytika/src/error/analytika_exception_of.dart';
import 'package:fiber_services_analytika/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' hide Database;

import '../../support/analytika_matchers.dart';
import '../../support/sample_events.dart';

/// An event whose name the test chooses.
final class _NamedEvent extends SampleEvent {
  @override
  final AnalytikaEventName name;

  const _NamedEvent(this.name);

  @override
  Map<String, Object?> toJson() => const {};
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Analytika.dispose);

  test('a retention below one day is refused before anything opens', () async {
    // Arrange
    const options = AnalytikaOptions(retentionDays: 0);

    // Act
    final starting = startAnalytikaForTest(options: options, database: sqlite3.openInMemory());

    // Assert
    await expectLater(starting, throwsAnalytika(AnalytikaErrorCode.invalidOptions));
    expect(Analytika.isInitialized.value, isFalse);
  });

  test('a session timeout that is not positive is refused', () async {
    // Arrange
    const options = AnalytikaOptions(sessionTimeout: Duration.zero);

    // Act
    final starting = startAnalytikaForTest(options: options, database: sqlite3.openInMemory());

    // Assert
    await expectLater(starting, throwsAnalytika(AnalytikaErrorCode.invalidOptions));
  });

  test('a refused start can be tried again', () async {
    // Arrange
    await startAnalytikaForTest(
      options: const AnalytikaOptions(retentionDays: -1),
      database: sqlite3.openInMemory(),
    ).catchError((Object _) {});

    // Act
    await startAnalytikaForTest(database: sqlite3.openInMemory());

    // Assert
    expect(Analytika.isInitialized.value, isTrue);
  });

  test('an event with an empty name is refused, before initialize too', () {
    // Arrange
    const event = _NamedEvent(AnalytikaEventName(''));

    // Act
    void track() => trackEvent(event);

    // Assert
    expect(track, throwsAnalytika(AnalytikaErrorCode.emptyEventName));
  });

  test('each error of the database has its code, with it as cause', () {
    // Arrange
    final stack = StackTrace.current;
    final failures = <Object, AnalytikaErrorCode>{
      DatabaseNotEncryptedError(): AnalytikaErrorCode.notEncrypted,
      DatabaseKeyUnavailableError(StateError('locked')): AnalytikaErrorCode.keyUnavailable,
      DatabaseDowngradeError(module: ModuleName('analytika'), stored: 3, known: 1): AnalytikaErrorCode.newerVersion,
      const FileSystemException('full'): AnalytikaErrorCode.unavailable,
    };

    // Act
    final exceptions = {
      for (final failure in failures.keys)
        failure: analytikaExceptionOf(error: failure, stackTrace: stack, action: 'be opened'),
    };

    // Assert
    for (final entry in exceptions.entries) {
      expect(entry.value.code, failures[entry.key]);
      expect(entry.value.cause, same(entry.key));
      expect(entry.value.causeStackTrace, same(stack));
      expect(entry.value.message, isNotEmpty);
    }
  });

  test('an AnalytikaException goes through as it is', () {
    // Arrange
    const failure = AnalytikaException.notInitialized();

    // Act
    final exception = analytikaExceptionOf(error: failure, stackTrace: StackTrace.empty, action: 'x');

    // Assert
    expect(exception, same(failure));
    expect(exception.toString(), startsWith('AnalytikaException('));
  });
}
