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
import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/dao_harness.dart';

void main() {
  const paid = AnalytikaEventName('paid');
  late AnalytikaDaos daos;
  late SessionId session;
  late VisitId visit;

  setUp(() async {
    daos = AnalytikaDaos();
    await daos.initialize(isInMemory: true);
    session = addSession(daos: daos);
    visit = addVisit(daos: daos, session: session, screen: const ScreenName('/a'));
  });

  tearDown(() => daos.dispose());

  group('EventLineSelection', () {
    setUp(() => daos.events.insert(sessionId: session, visitId: null, at: day, name: paid, fields: const {}));

    test('reads, streams and finds the events of the filter', () async {
      // Arrange
      final selection = daos.events.where(const EventFilter(names: [paid]));

      // Act
      final streamed = await selection.stream().first;

      // Assert
      expect(streamed.single.name, paid);
      expect(selection.exists(), isTrue);
      expect(selection.count(limit: 1), 1);
    });

    test('deletes the events of the filter', () {
      // Arrange
      final selection = daos.events.where(const EventFilter(names: [paid]));

      // Act
      selection.delete();

      // Assert
      expect(selection.exists(), isFalse);
    });
  });

  group('InteractionSelection', () {
    setUp(
      () => daos.interactions.insert(
        sessionId: session,
        visitId: visit,
        at: day,
        draft: const InteractionDraft(kind: InteractionKind.tap),
      ),
    );

    test('reads, streams and counts the interactions of the session', () async {
      // Arrange
      final selection = daos.interactions.session(session);

      // Act
      final streamed = await selection.stream().first;

      // Assert
      expect(streamed.single.kind, InteractionKind.tap);
      expect(selection.get().single.kind, InteractionKind.tap);
      expect(selection.count(), 1);
      expect(selection.exists(), isTrue);
    });

    test('deletes the interactions of the session', () {
      // Arrange
      final selection = daos.interactions.session(session);

      // Act
      selection.delete();

      // Assert
      expect(selection.exists(), isFalse);
    });
  });

  group('VisitSelection', () {
    test('reads, streams and counts the visits of the ids', () async {
      // Arrange
      final selection = daos.visits.keys([visit]);

      // Act
      final streamed = await selection.stream().first;

      // Assert
      expect(streamed.single.id, visit);
      expect(selection.get().single.id, visit);
      expect(selection.count(), 1);
      expect(selection.exists(), isTrue);
    });

    test('deletes the visits of the ids', () {
      // Arrange
      final selection = daos.visits.keys([visit]);

      // Act
      selection.delete();

      // Assert
      expect(selection.exists(), isFalse);
    });
  });

  group('RunAtKey', () {
    test('reads, streams and counts the run', () async {
      // Arrange
      final run = daos.runs.key(addRun(daos: daos));

      // Act
      final streamed = await run.stream().first;

      // Assert
      expect(streamed, isNotNull);
      expect(run.require().id, streamed!.id);
      expect(run.count(), 1);
      expect(run.exists(), isTrue);
    });

    test('deletes the run', () {
      // Arrange
      final run = daos.runs.key(addRun(daos: daos));

      // Act
      run.delete();

      // Assert
      expect(run.get(), isNull);
    });
  });

  group('SettingAtKey', () {
    test('reads, streams and counts a setting saved', () async {
      // Arrange
      final setting = daos.settings.key(AnalytikaSetting.firstVersion)..save('1.0.0');

      // Act
      final streamed = await setting.stream().first;

      // Assert
      expect(streamed, '1.0.0');
      expect(setting.require(), '1.0.0');
      expect(setting.count(), 1);
      expect(setting.exists(), isTrue);
    });

    test('inserts a setting only once', () {
      // Arrange
      final setting = daos.settings.key(AnalytikaSetting.firstVersion);

      // Act
      final isFirstInserted = setting.insert('1.0.0');
      final isSecondInserted = setting.insert('2.0.0');

      // Assert
      expect(isFirstInserted, isTrue);
      expect(isSecondInserted, isFalse);
      expect(setting.get(), '1.0.0');
    });

    test('deletes a setting', () {
      // Arrange
      final setting = daos.settings.key(AnalytikaSetting.firstVersion)..save('1.0.0');

      // Act
      setting.delete();

      // Assert
      expect(setting.exists(), isFalse);
    });
  });

  group('SettingSelection', () {
    test('reads, streams and counts the settings', () async {
      // Arrange
      daos.settings.key(AnalytikaSetting.firstVersion).save('1.0.0');

      // Act
      final streamed = await daos.settings.all.stream().first;

      // Assert
      expect(streamed, {AnalytikaSetting.firstVersion: '1.0.0'});
      expect(daos.settings.all.count(), 1);
      expect(daos.settings.all.exists(), isTrue);
    });

    test('deletes every setting', () {
      // Arrange
      daos.settings.key(AnalytikaSetting.firstVersion).save('1.0.0');

      // Act
      daos.settings.all.delete();

      // Assert
      expect(daos.settings.all.exists(), isFalse);
    });
  });

  group('ContextDao.unused', () {
    test('reads, streams and counts the contexts no row uses', () async {
      // Arrange
      daos.contexts.rowOf(const AnalytikaContext(locale: 'en-US'));

      // Act
      final streamed = await daos.contexts.unused.stream().first;

      // Assert
      expect(streamed.single.context.locale, 'en-US');
      expect(daos.contexts.unused.get(), hasLength(1));
      expect(daos.contexts.unused.count(), 1);
      expect(daos.contexts.unused.exists(), isTrue);
    });
  });

  group('AnalytikaIssues', () {
    test('streams the issues reported', () async {
      // Arrange
      final heard = AnalytikaIssues.stream.first;

      // Act
      AnalytikaIssues.report(
        const WriteFailure(action: 'write the visit', error: 'disk full', stackTrace: StackTrace.empty),
      );

      // Assert
      expect((await heard).message, 'The analytics could not write the visit: disk full');
    });
  });
}
