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
import 'dart:math';

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_app_analytika/fiber_app_analytika.dart';
import 'package:fiber_app_analytika/src/screen/section/screen_scanner.dart';
import 'package:fiber_app_analytika/testing.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/recorded.dart';
import '../../support/recording_harness.dart';
import '../../support/root_harness.dart';
import '../../support/scenario_harness.dart';

void main() {
  tearDown(() => AnalytikaApp.describer = null);

  testScenario(
    description: 'a screen is named by the name of its route',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        rootApp(routes: {'/': (context) => const Text('Home'), '/settings': (context) => const Text('Settings')}),
      );

      // Act
      unawaited(tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/settings'));
      await tester.pumpAndSettle();

      // Assert
      expect(latestVisits().map((visit) => visit.screen.value), ['/', '/settings']);
      expect(currentVisit().screen, const ScreenName('/settings'));
    },
  );

  testScenario(
    description:
        'a describer names a screen by its pattern and records its '
        'parameters',
    body: (tester) async {
      // Arrange
      AnalytikaApp.describer = describeFake;

      // Act
      await tester.pumpWidget(
        rootApp(
          onGenerateRoute: (settings) => MaterialPageRoute<void>(
            settings: const RouteSettings(
              name: '/store/42?tab=2',
              arguments: FakeRouteState(pattern: '/store/:storeId', path: {'storeId': '42'}, query: {'tab': '2'}),
            ),
            builder: (context) => const Text('Store'),
          ),
        ),
      );

      // Assert
      final visit = currentVisit();
      expect(visit.screen, const ScreenName('/store/:storeId'));
      expect(visit.parameters, const [
        ScreenParameter(name: ScreenParameterName('storeId'), value: '42', source: ScreenParameterSource.path),
        ScreenParameter(name: ScreenParameterName('tab'), value: '2', source: ScreenParameterSource.query),
      ]);
    },
  );

  testScenario(
    description:
        'the parameters of the describer are recorded, never an '
        'email address',
    body: (tester) async {
      // Arrange
      AnalytikaApp.describer = describeFake;

      // Act
      await tester.pumpWidget(
        rootApp(
          onGenerateRoute: (settings) => MaterialPageRoute<void>(
            settings: const RouteSettings(
              arguments: FakeRouteState(
                pattern: '/profile/:userId',
                path: {'userId': '7'},
                query: {'invite': 'ana@example.com', 'tab': 'posts'},
              ),
            ),
            builder: (context) => const Text('Profile'),
          ),
        ),
      );

      // Assert
      expect(currentVisit().parameters.map((parameter) => parameter.name), [
        const ScreenParameterName('userId'),
        const ScreenParameterName('tab'),
      ]);
    },
  );

  testScenario(
    description: 'a tap counts on the visit and on its screen at once',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        rootApp(
          home: ElevatedButton(onPressed: () {}, child: const Text('Go')),
        ),
      );
      final heard = <int?>[];
      final subscription = watchRecorded(() => currentVisitOrNull()?.taps).listen(heard.add);
      await tester.pump();

      // Act
      await tester.tap(find.text('Go'));
      await tester.pump();

      // Assert
      expect(heard, [0, 1]);
      expect(
        latestVisits()
            .where((visit) => visit.screen == const ScreenName('/'))
            .fold(0, (taps, visit) => taps + visit.taps),
        1,
      );
      subscription.cancel().ignore();
    },
  );

  testScenario(
    description: 'dead taps and rage taps count on the visit',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(rootApp(home: const SizedBox.expand()));

      // Act
      for (var i = 0; i < 4; i++) {
        await tapAndWait(tester: tester, position: const Offset(100, 100), after: const Duration(milliseconds: 100));
      }

      // Assert
      final visit = currentVisit();
      expect(visit.deadTaps, 4);
      expect(visit.rageTaps, 1);
      expect(visit.taps, 0);
    },
  );

  testScenario(
    description:
        'the counters written so far survive an app stopped by the '
        'system',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        rootApp(
          home: ElevatedButton(onPressed: () {}, child: const Text('Go')),
        ),
      );

      // Act
      await tester.tap(find.text('Go'));
      await tester.tap(find.text('Go'));

      // Assert
      final row = rawRows('analytika_screen_visits').single;
      expect(row['taps'], 2);
      expect(row['exit'], isNull);
    },
  );

  testScenario(
    description: 'a dialog over the screen stops its visible time',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        rootApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => const AlertDialog(content: Text('Hi')),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      // Act
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      final covered = currentVisit();
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));

      // Assert
      expect(covered.visibleTime, lessThan(const Duration(seconds: 3)));
      expect(covered.activeTime, greaterThan(const Duration(seconds: 7)));
      final visit = currentVisit();
      expect(visit.visibleTime, lessThan(covered.visibleTime + const Duration(seconds: 2)));
      expect(visit.visibleTime, greaterThan(covered.visibleTime));
    },
  );

  testScenario(
    description: 'the background stops the visible time',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(rootApp(home: const Text('Home')));
      await tester.pump(const Duration(seconds: 2));

      // Act
      goToBackground(tester);
      await tester.pump(const Duration(seconds: 10));
      comeBack(tester);
      await tester.pump(const Duration(seconds: 1));

      // Assert
      expect(currentVisit().visibleTime, const Duration(seconds: 3));
    },
  );

  testScenario(
    description:
        'the time to the first interaction is the visible time '
        'before the first tap',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        rootApp(
          home: ElevatedButton(onPressed: () {}, child: const Text('Go')),
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      // Act
      await tester.tap(find.text('Go'));
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.text('Go'));

      // Assert
      expect(currentVisit().timeToFirstInteraction, const Duration(seconds: 2));
    },
  );

  testScenario(
    description: 'a keyed section is seen once shown for a second',
    body: (tester) async {
      // Arrange
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(rootApp(home: keyedSections(controller: controller)));
      final heard = <int?>[];
      final subscription = watchRecorded(() => currentVisitOrNull()?.sectionsSeen).listen(heard.add);
      await tester.pump();

      // Act
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      // Assert
      expect(seenSections(), ['s0', 's1', 's2']);
      expect(currentVisit().sectionsSeen, 3);
      expect(heard, [0, 3]);
      expect(currentVisit().sections.map((section) => section.order), [1, 2, 3]);
      subscription.cancel().ignore();
    },
  );

  testScenario(
    description: 'a section is not seen a moment before its second',
    body: (tester) async {
      // Arrange
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(rootApp(home: keyedSections(controller: controller)));
      await tester.pump();

      // Act
      await tester.pump(const Duration(milliseconds: 999));
      final before = seenSections();
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();

      // Assert
      expect(before, isEmpty);
      expect(seenSections(), ['s0', 's1', 's2']);
    },
  );

  testScenario(
    description: 'half of a section shown counts, less does not',
    body: (tester) async {
      // Arrange
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(rootApp(home: keyedSections(controller: controller)));

      // Act
      controller.jumpTo(98);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(seconds: 2));
      final belowHalf = seenSections();
      controller.jumpTo(100);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(seconds: 2));

      // Assert
      expect(belowHalf, isNot(contains('s3')));
      expect(seenSections(), contains('s3'));
    },
  );

  testScenario(
    description: 'a semantics label and an AnalytikaName make sections',
    body: (tester) async {
      // Arrange
      final widget = ListView(
        children: [
          Semantics(label: 'offers', child: const SizedBox(height: 100)),
          const AnalytikaName(name: SectionName('reviews'), child: SizedBox(height: 100)),
        ],
      );

      // Act
      await tester.pumpWidget(rootApp(home: widget));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      // Assert
      expect(seenSections(), ['offers', 'reviews']);
    },
  );

  testScenario(
    description: 'the sections of a nested scrollable show as it scrolls',
    body: (tester) async {
      // Arrange
      final inner = ScrollController();
      addTearDown(inner.dispose);
      await tester.pumpWidget(
        rootApp(
          home: ListView(
            children: [
              SizedBox(
                key: const ValueKey('carousel'),
                height: 200,
                child: ListView(
                  controller: inner,
                  scrollDirection: Axis.horizontal,
                  children: [for (var i = 0; i < 4; i++) SizedBox(key: ValueKey('card$i'), width: 600)],
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      final before = seenSections();

      // Act
      await tester.drag(find.byKey(const ValueKey('card0')), const Offset(-1200, 0));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      // Assert
      expect(before, unorderedEquals(['carousel', 'card0']));
      expect(seenSections(), containsAll(['card2']));
      final depth = currentVisit().scrolls.single;
      expect(depth.scrollable, const ScrollableName('carousel'));
      expect(depth.percent, greaterThan(0));
      expect(currentVisit().timeToFirstInteraction, isNotNull);
    },
  );

  testScenario(
    description: 'nothing inside an AnalytikaIgnore is recorded',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        rootApp(
          home: Scaffold(
            body: AnalytikaIgnore(
              child: Column(
                children: [
                  const SizedBox(key: ValueKey('secret'), height: 100),
                  ElevatedButton(onPressed: () {}, child: const Text('Pay')),
                  const TextField(key: ValueKey('card')),
                ],
              ),
            ),
          ),
        ),
      );

      // Act
      await tester.tap(find.text('Pay'));
      await tester.tap(find.byType(TextField));
      await tester.pump(const Duration(seconds: 2));

      // Assert
      final visit = currentVisit();
      expect(visit.taps, 0);
      expect(visit.fieldsFocused, 0);
      expect(visit.sections, isEmpty);
      expect(latestInteractions(), isEmpty);
    },
  );

  testScenario(
    description: 'a snack bar shown is counted once',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        rootApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved'))),
                child: const Text('Save'),
              ),
            ),
          ),
        ),
      );

      // Act
      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      // Assert
      expect(currentVisit().snackBars, 1);
    },
  );

  testScenario(
    description: 'an error under a text field is counted when it appears',
    body: (tester) async {
      // Arrange
      final form = GlobalKey<FormState>();
      await tester.pumpWidget(
        rootApp(
          home: Scaffold(
            body: Form(
              key: form,
              child: Column(
                children: [
                  TextFormField(validator: (value) => 'Required'),
                  ElevatedButton(onPressed: () => form.currentState?.validate(), child: const Text('Send')),
                ],
              ),
            ),
          ),
        ),
      );

      // Act
      await tester.tap(find.text('Send'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Send'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Assert
      expect(currentVisit().fieldErrors, 1);
      expect(currentVisit().snackBars + currentVisit().fieldErrors, 1);
    },
  );

  testScenario(
    description: 'a field focused and the keyboard shown are counted',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(rootApp(home: const Scaffold(body: TextField())));

      // Act
      await tester.tap(find.byType(TextField));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();

      // Assert
      final visit = currentVisit();
      expect(visit.fieldsFocused, 1);
      expect(visit.keyboardShows, 1);
    },
  );

  testScenario(
    description:
        'the frames over the budget count as slow only while the '
        'screen is visible',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        rootApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showDialog<void>(context: context, builder: (context) => const Text('Hi')),
              child: const Text('Open'),
            ),
          ),
        ),
      );

      // Act
      addFrameTimingsForTest([frameOf(40), frameOf(8)]);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      addFrameTimingsForTest([frameOf(40)]);

      // Assert
      final visit = currentVisit();
      expect(visit.jankyFrames, 2);
      expect(visit.slowFrames, 1);
    },
  );

  testScenario(
    description: 'the scroll depth grows live',
    body: (tester) async {
      // Arrange
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(rootApp(home: keyedSections(controller: controller)));
      final heard = <int?>[];
      final subscription = watchRecorded(() => currentVisitOrNull()?.maxScrollPercent).listen(heard.add);
      await tester.pump();

      // Act
      controller.jumpTo(300);
      await tester.pump();
      controller.jumpTo(100);
      await tester.pump();

      // Assert
      expect(heard, [null, 50]);
      expect(currentVisit().scrolls.single.percent, 50);
      expect(currentVisit().scrolls.single.scrollable, const ScrollableName('vertical 1'));
      subscription.cancel().ignore();
    },
  );

  testScenario(
    description: 'each visit ends with its exit reason',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        rootApp(
          routes: {
            '/': (context) => const Text('Home'),
            '/a': (context) => const Text('A'),
            '/b': (context) => const Text('B'),
          },
        ),
      );
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));

      // Act
      unawaited(navigator.pushNamed('/a'));
      await tester.pumpAndSettle();
      unawaited(navigator.pushReplacementNamed('/b'));
      await tester.pumpAndSettle();
      navigator.pop();
      await tester.pumpAndSettle();

      // Assert
      expect(latestVisits().map((visit) => visit.exit), [
        ScreenExit.covered,
        ScreenExit.replaced,
        ScreenExit.back,
        null,
      ]);
      final home = latestVisits().where((visit) => visit.screen == const ScreenName('/')).toList();
      expect(home, hasLength(2));
      expect(home.map((visit) => visit.exit).whereType<ScreenExit>().toList(), [ScreenExit.covered]);
    },
  );

  testScenario(
    description:
        'what a screen adds up to and how often its sections are '
        'seen',
    body: (tester) async {
      // Arrange
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        rootApp(
          routes: {
            '/': (context) => keyedSections(controller: controller),
            '/other': (context) => const Text('Other'),
          },
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(navigator.pushNamed('/other'));
      await tester.pumpAndSettle();

      // Act
      navigator.pop();
      await tester.pumpAndSettle();
      controller.jumpTo(600);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(seconds: 2));

      // Assert
      final home = latestVisits().where((visit) => visit.screen == const ScreenName('/')).toList();
      expect(home, hasLength(2));
      expect(home.map((visit) => visit.maxScrollPercent).whereType<int>(), [100]);
      expect(home.last.visibleTime, greaterThan(Duration.zero));
      int seenIn(String section) =>
          home.where((visit) => visit.sections.any((seen) => seen.section.value == section && seen.isSeen)).length;
      int shownIn(String section) =>
          home.where((visit) => visit.sections.any((shown) => shown.section.value == section)).length;
      expect(seenIn('s0'), 1);
      expect(seenIn('s3'), 1);
      expect(shownIn('s0'), 2);
    },
  );

  testScenario(
    description: 'nothing is recorded while no session runs',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        rootApp(
          home: ElevatedButton(onPressed: () {}, child: const Text('Go')),
        ),
      );

      // Act
      await tester.tap(find.text('Go'));
      await tester.pump(const Duration(seconds: 2));

      // Assert
      expect(AnalytikaLink.visitId, isNull);
      expect(recordedSessionCount(), 0);
    },
    isSessionStarted: false,
  );

  testScenario(
    description: 'two hundred sections are each measured once a frame, and no more than maxSections',
    body: (tester) async {
      // Arrange
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        rootApp(
          home: SingleChildScrollView(
            controller: controller,
            child: Column(children: [for (var i = 0; i < 200; i++) CountedSection(key: ValueKey('s$i'))]),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      final scanner = ScreenScanner();
      const sections = SectionOptions();
      const capped = SectionOptions(maxSections: 20);
      final measures = <int>[];
      final cappedMeasures = <int>[];
      int measuresOf(SectionOptions options) {
        CountedSection.measures = 0;
        scanner.scan(
          root: tester.element(find.byType(SingleChildScrollView)),
          visibleFraction: options.visibleFraction,
          maxSections: options.maxSections,
        );
        return CountedSection.measures;
      }

      // Act
      for (var frame = 0; frame < 60; frame++) {
        controller.jumpTo(frame * 40.0);
        await tester.pump(const Duration(microseconds: 16667));
        measures.add(measuresOf(sections));
        cappedMeasures.add(measuresOf(capped));
      }

      // Assert
      debugPrint(
        '200 sections, 60 frames of scroll: ${measures.reduce(max)} measures a frame, '
        '${cappedMeasures.reduce(max)} with maxSections 20',
      );
      expect(measures, everyElement(200));
      expect(cappedMeasures, everyElement(20));
      expect(currentVisit().sections, isNotEmpty);
    },
  );
}

/// A section of 60 logical pixels that counts how many times the scanner
/// measures where it shows on the screen.
final class CountedSection extends SingleChildRenderObjectWidget {
  /// The measures since the last reset, of every section.
  static int measures = 0;

  const CountedSection({super.key});

  @override
  RenderObject createRenderObject(BuildContext context) => _CountedBox();
}

final class _CountedBox extends RenderConstrainedBox {
  _CountedBox() : super(additionalConstraints: const BoxConstraints.tightFor(width: double.infinity, height: 60));

  @override
  Matrix4 getTransformTo(RenderObject? target) {
    CountedSection.measures++;
    return super.getTransformTo(target);
  }
}
