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
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:fiber_services_analytika/testing.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/analytika_matchers.dart';
import '../support/sample_events.dart';
import '../support/scenario_harness.dart';
import '../support/shown_app.dart';

/// A sender that keeps what it is given, fails while [failures] is above
/// zero, and waits for [gate] when one is set.
final class _Sender implements AnalytikaSender {
  final List<String> sent = [];
  int failures = 0;
  Completer<void>? gate;

  @override
  Future<void> send(String export) async {
    await gate?.future;
    if (failures > 0) {
      failures--;
      throw const SocketException('Offline.');
    }
    sent.add(export);
  }
}

const MethodChannel _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

Map<String, Object?> _decoded(String json) => jsonDecode(json) as Map<String, Object?>;

List<Object?> _sessionsOf(String json) => _decoded(json)['sessions']! as List<Object?>;

Future<void> _initialize(AnalytikaSender? sender) async {
  await startAnalytikaForTest(sender: sender, database: sqlite3.openInMemory());
}

/// Starts [count] sessions by sending the app to the background past the
/// session timeout.
Future<void> _sessions({required WidgetTester tester, required int count}) async {
  for (var i = 1; i < count; i++) {
    goToBackground(tester);
    await tester.pump(const Duration(hours: 1));
    comeBack(tester);
  }
}

void main() {
  group('export', () {
    testScenario(
      description: 'the latest 0 sessions is an export without sessions',
      body: (tester) async {
        // Arrange
        await _sessions(tester: tester, count: 3);

        // Act
        final json = Analytika.share.toJson(const SessionQuery(limit: 0));

        // Assert
        expect(_sessionsOf(json), isEmpty);
        expect(_decoded(json)['sessionCount'], 3);
      },
    );

    testScenario(
      description:
          'a negative count of sessions is refused with a typed '
          'error',
      body: (tester) async {
        // Arrange
        await _sessions(tester: tester, count: 2);

        // Act
        void export() => Analytika.share.toJson(const SessionQuery(limit: -1));

        // Assert
        expect(export, throwsAnalytika(AnalytikaErrorCode.invalidQuery));
      },
    );

    testScenario(
      description: 'a huge count of sessions exports every session',
      body: (tester) async {
        // Arrange
        await _sessions(tester: tester, count: 3);

        // Act
        final json = Analytika.share.toJson(const SessionQuery(limit: 1 << 62));

        // Assert
        expect(_sessionsOf(json), hasLength(3));
      },
    );

    testScenario(
      description: 'the latest sessions are the newest ones',
      body: (tester) async {
        // Arrange
        await _sessions(tester: tester, count: 3);

        // Act
        final json = Analytika.share.toJson(const SessionQuery(limit: 2));

        // Assert
        expect(_sessionsOf(json).map((session) => (session! as Map<String, Object?>)['number']), [3, 2]);
      },
    );

    testScenario(
      description:
          'quotes, backslashes, new lines and emoji survive the '
          'export',
      body: (tester) async {
        // Arrange
        const screen = 'he said "hi"\\\n\t😀</script>';
        showScreen(screen: const ScreenName(screen));

        // Act
        final json = Analytika.share.toJson();

        // Assert
        final session = _sessionsOf(json).single! as Map<String, Object?>;
        final visit = (session['visits']! as List<Object?>).single! as Map<String, Object?>;
        expect(visit['screen'], screen);
      },
    );

    testScenario(
      description: 'the time of the export follows the clock of the analytics',
      body: (tester) async {
        // Arrange
        final before = clock.now().toUtc();
        await tester.pump(const Duration(days: 3));

        // Act
        final json = Analytika.share.toJson();

        // Assert
        final exportedAt = DateTime.parse(_decoded(json)['exportedAt']! as String);
        expect(exportedAt.difference(before).inDays, 3);
      },
    );

    testWidgets('a file written to a folder that cannot be written throws '
        'an unavailable exception caused by the file system', (tester) async {
      // Arrange
      final folder = Directory.systemTemp.createTempSync('analytika');
      addTearDown(() => folder.deleteSync(recursive: true));
      final readOnly = Directory('${folder.path}/missing/deeper');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_pathProvider, (call) async => readOnly.path);
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_pathProvider, null));
      await _initialize(null);

      // Act
      final error = await tester.runAsync(() async {
        try {
          await Analytika.share.writeFile();
          return null;
        } on AnalytikaException catch (error) {
          return error;
        }
      });

      // Assert
      expect(error, isAnalytikaException(AnalytikaErrorCode.unavailable));
      expect(error!.cause, isA<FileSystemException>());
      await Analytika.dispose();
    });

    testWidgets('the file holds the export of the latest sessions', (tester) async {
      // Arrange
      final folder = Directory.systemTemp.createTempSync('analytika');
      addTearDown(() => folder.deleteSync(recursive: true));
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_pathProvider, (call) async => folder.path);
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_pathProvider, null));
      await _initialize(null);
      Analytika.events.track(const ProductAdded());

      // Act
      final path = await tester.runAsync(() => Analytika.share.writeFile(const SessionQuery(limit: 1)));

      // Assert
      final json = await tester.runAsync(() => File(path!).readAsString());
      expect(File(path!).parent.path, folder.path);
      final session = _sessionsOf(json!).single! as Map<String, Object?>;
      expect(session['events']! as List<Object?>, hasLength(1));
      await Analytika.dispose();
    });
  });

  group('send', () {
    testWidgets('send says why nothing was sent', (tester) async {
      // Arrange
      final before = await Analytika.share.send();
      await startAnalytikaForTest(database: sqlite3.openInMemory());

      // Act
      final withoutSender = await Analytika.share.send();

      // Assert
      expect(before, AnalytikaSendResult.notInitialized);
      expect(withoutSender, AnalytikaSendResult.noSender);
      await Analytika.dispose();
    });

    testWidgets('a failing sender throws a send failure caused by its error, '
        'and the next send works', (tester) async {
      // Arrange
      final sender = _Sender()..failures = 1;
      await _initialize(sender);
      final failure = await Analytika.share.send().then<Object?>((_) => null, onError: (Object error) => error);
      Analytika.events.track(const ProductAdded());

      // Act
      final result = await Analytika.share.send();

      // Assert
      expect(failure, isAnalytikaException(AnalytikaErrorCode.sendFailed));
      expect((failure! as AnalytikaException).cause, isA<SocketException>());
      expect(result, AnalytikaSendResult.sent);
      expect(sender.sent, hasLength(1));
      expect(Analytika.events.ofSession(Analytika.sessions.currentId!).value, hasLength(1));
      await Analytika.dispose();
    });

    testWidgets('two sends send the same sessions twice', (tester) async {
      // Arrange
      final sender = _Sender();
      await _initialize(sender);
      await Analytika.share.send();

      // Act
      await Analytika.share.send();

      // Assert
      expect(sender.sent, hasLength(2));
      expect(_sessionsOf(sender.sent.first).length, _sessionsOf(sender.sent.last).length);
      await Analytika.dispose();
    });

    testWidgets('a slow sender holds the send until it answers, and dispose '
        'does not wait for it', (tester) async {
      // Arrange
      final sender = _Sender()..gate = Completer<void>();
      await _initialize(sender);
      var isDone = false;
      final sending = Analytika.share.send().then((_) => isDone = true);
      await tester.pump(const Duration(minutes: 5));
      final isDoneBefore = isDone;

      // Act
      await Analytika.dispose();
      sender.gate!.complete();
      await sending;

      // Assert
      expect(isDoneBefore, isFalse);
      expect(isDone, isTrue);
      expect(sender.sent, hasLength(1));
    });

    testWidgets('a negative count of sessions is refused by send too', (tester) async {
      // Arrange
      await _initialize(_Sender());

      // Act
      final sending = Analytika.share.send(const SessionQuery(limit: -5));

      // Assert
      await expectLater(sending, throwsAnalytika(AnalytikaErrorCode.invalidQuery));
      await Analytika.dispose();
    });
  });
}
