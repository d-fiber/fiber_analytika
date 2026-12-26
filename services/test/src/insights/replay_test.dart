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

import 'dart:ui';

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:fiber_services_analytika/src/analytika_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/insight_harness.dart';
import '../../support/read_harness.dart' show Heard, settle;
import '../../support/seed_screens.dart';

/// The replay of the session being recorded.
List<ReplayEvent> _replay() => Analytika.sessions.replay(currentId()).value;

/// The types of the events of [events].
List<String> _types(List<ReplayEvent> events) => events.map((event) => event.type).toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testInsight(
    description: 'a session nobody has gives an empty replay',
    body: () async {
      // Arrange
      await launch();

      // Act
      final replay = Analytika.sessions.replay(const SessionId(999)).value;

      // Assert
      expect(replay, isEmpty);
    },
  );

  testInsight(
    description: 'a session replays its steps in the order they happened',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      wait(const Duration(seconds: 1));
      tap(x: 0.25, y: 0.75);
      wait(const Duration(seconds: 1));
      seedScroll(scrollable: const ScrollableName('feed'), percent: 35, steps: [30]);
      wait(const Duration(seconds: 1));
      wait(SectionOptions.defaultSeenAfter);
      seedSections([const SectionName('offers')]);
      wait(const Duration(seconds: 1));
      seedFieldError();
      Analytika.interactions.errorShown(const AnalytikaId('refused'));
      wait(const Duration(seconds: 1));

      // Act
      show(screen: '/next');

      // Assert
      final replay = _replay();
      expect(_types(replay), [
        'screenEntered',
        'tap',
        'scroll',
        'sectionSeen',
        'errorsShown',
        'errorsShown',
        'screenLeft',
        'screenEntered',
      ]);
      final tapped = replay[1] as ReplayTap;
      expect(tapped.x, 0.25);
      expect(tapped.y, 0.75);
      expect((replay[2] as ReplayScroll).depth, 30);
      expect((replay[3] as ReplaySectionSeen).section, const SectionName('offers'));
      expect((replay[6] as ReplayScreenLeft).exit, ScreenExit.covered);
      expect(replay.map((event) => event.at).toList(), orderedEquals([...replay.map((event) => event.at)]..sort()));
    },
  );

  testInsight(
    description: 'a field focus starts when the field got the focus',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/form');
      final start = insightTime.now;
      wait(const Duration(seconds: 4));

      // Act
      AnalytikaState.record(
        const InteractionDraft(
          kind: InteractionKind.fieldFocus,
          target: AnalytikaTarget(label: 'email', source: TargetSource.key),
          amount: 4000,
        ),
      );

      // Assert
      final focus = _replay().whereType<ReplayFieldFocus>().single;
      expect(focus.at, start);
      expect(focus.duration, const Duration(seconds: 4));
      expect(focus.field.label, 'email');
    },
  );

  testInsight(
    description: 'the trips to the background are replayed',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      final binding = TestWidgetsFlutterBinding.instance..handleAppLifecycleStateChanged(AppLifecycleState.paused);
      wait(const Duration(minutes: 1));

      // Act
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      // Assert
      expect(_replay().whereType<ReplayLifecycle>().map((event) => event.isForeground), [false, true]);
    },
  );

  testInsight(
    description: 'a rage tap is replayed with its taps',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');

      // Act
      tap(kind: InteractionKind.rageTap, amount: 5);

      // Assert
      expect(_replay().whereType<ReplayRageTap>().single.taps, 5);
    },
  );

  testInsight(
    description: 'the session of a killed run ends without a screen left',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/crash');
      final killed = currentId();

      // Act
      await killAndRelaunch();

      // Assert
      expect(_types(Analytika.sessions.replay(killed).value), ['screenEntered']);
    },
  );

  testInsight(
    description:
        'a replay past its limit ends with how many steps were left '
        'out',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');

      // Act
      for (var i = 0; i < ReplayEvent.limit + 5; i++) {
        tap();
      }

      // Assert
      final replay = _replay();
      expect(replay, hasLength(ReplayEvent.limit + 1));
      expect((replay.last as ReplayTruncated).dropped, 6);
    },
  );

  testInsight(
    description: 'a replay holds no text',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      tap();

      // Act
      final json = _replay().map((event) => event.toJson());

      // Assert
      for (final event in json) {
        expect(event.keys, isNot(contains('text')));
        expect(event.keys, isNot(contains('value')));
      }
    },
  );

  testInsight(
    description: 'the stream adds the replay as the session goes on',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      final heard = Heard(Analytika.sessions.replay(currentId()).stream);
      await settle();

      // Act
      tap();
      await settle();

      // Assert
      expect(heard.values.map((events) => events.length), [1, 2]);
      await heard.cancel();
    },
  );
}
