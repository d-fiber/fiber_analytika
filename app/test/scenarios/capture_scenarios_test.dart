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

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_app_analytika/fiber_app_analytika.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/recorded.dart';
import '../support/recording_harness.dart';
import '../support/scenario_harness.dart';

const Offset _spot = Offset(100, 100);

const Widget _blank = ColoredBox(color: Colors.white, child: SizedBox.expand());

Widget _list({required int count, Axis axis = Axis.vertical}) => ListView(
  scrollDirection: axis,
  children: [for (var i = 0; i < count; i++) SizedBox(width: 100, height: 100, child: Text('$i'))],
);

Future<void> _tapTimes({required WidgetTester tester, required List<Offset> positions, required Duration gap}) async {
  for (final position in positions) {
    await tapAndWait(tester: tester, position: position, after: gap);
  }
}

void main() {
  group('taps', () {
    testScenario(
      description:
          'a tap on a button inside a tappable card names the button '
          'only',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(
          scenarioApp(
            Scaffold(
              body: Tracked(
                id: const AnalytikaId('card'),
                child: InkWell(
                  onTap: () {},
                  child: SizedBox(
                    height: 200,
                    child: Center(
                      child: Tracked(
                        id: const AnalytikaId('like'),
                        child: IconButton(onPressed: () {}, icon: const Icon(Icons.favorite)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        // Act
        await tester.tap(find.byType(IconButton));
        await tester.tapAt(const Offset(20, 20));

        // Assert
        expect(latestTaps().map((tap) => tap.target.label), ['like', 'card']);
        expect(latestTaps().map((tap) => tap.kind), [TapKind.tap, TapKind.tap]);
      },
    );

    testScenario(
      description:
          'a tap on a layer painted over a button is a dead tap, as '
          'the button never sees it',
      body: (tester) async {
        // Arrange
        var pressed = 0;
        await tester.pumpWidget(
          scenarioApp(
            Stack(
              children: [
                Center(
                  child: Tracked(
                    id: const AnalytikaId('pay'),
                    child: FilledButton(onPressed: () => pressed++, child: const Text('Pay')),
                  ),
                ),
                const Positioned.fill(child: ColoredBox(color: Color(0x10000000))),
              ],
            ),
          ),
        );

        // Act
        await tester.tapAt(tester.getCenter(find.text('Pay')));

        // Assert
        expect(pressed, 0);
        expect(latestTaps().single.kind, TapKind.deadTap);
      },
    );

    testScenario(
      description:
          'a tap through a layer that ignores pointers names the '
          'button below',
      body: (tester) async {
        // Arrange
        var pressed = 0;
        await tester.pumpWidget(
          scenarioApp(
            Stack(
              children: [
                Center(
                  child: Tracked(
                    id: const AnalytikaId('pay'),
                    child: FilledButton(onPressed: () => pressed++, child: const Text('Pay')),
                  ),
                ),
                const Positioned.fill(
                  child: IgnorePointer(child: ColoredBox(color: Color(0x10000000))),
                ),
              ],
            ),
          ),
        );

        // Act
        await tester.tapAt(tester.getCenter(find.text('Pay')));

        // Assert
        expect(pressed, 1);
        expect(latestTaps().single.target.label, 'pay');
      },
    );

    testScenario(
      description: 'two fingers on two buttons at once are two taps',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(
          scenarioApp(
            Row(
              children: [
                Expanded(
                  child: Tracked(
                    id: const AnalytikaId('left'),
                    child: TextButton(onPressed: () {}, child: const Text('L')),
                  ),
                ),
                Expanded(
                  child: Tracked(
                    id: const AnalytikaId('right'),
                    child: TextButton(onPressed: () {}, child: const Text('R')),
                  ),
                ),
              ],
            ),
          ),
        );
        final left = await tester.startGesture(tester.getCenter(find.text('L')));
        final right = await tester.startGesture(tester.getCenter(find.text('R')), pointer: 7);

        // Act
        await left.up();
        await right.up();

        // Assert
        expect(latestTaps().map((tap) => tap.target.label), ['left', 'right']);
        expect(latestTaps().map((tap) => tap.kind), [TapKind.tap, TapKind.tap]);
      },
    );

    testScenario(
      description: 'ten very fast taps are ten rows and one rage tap',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(_blank));

        // Act
        await _tapTimes(tester: tester, positions: List.filled(10, _spot), gap: const Duration(milliseconds: 20));

        // Assert
        expect(latestTaps(), hasLength(10));
        expect(latestRageTaps().single.count, 4);
      },
    );

    testScenario(
      description: 'a cancelled pointer is no tap',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(_blank));
        final gesture = await tester.startGesture(_spot);

        // Act
        await gesture.cancel();

        // Assert
        expect(latestTaps(), isEmpty);
      },
    );

    testScenario(
      description: 'a press that slides off a button is no tap',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(
          scenarioApp(
            Center(
              child: TextButton(onPressed: () {}, child: const Text('Slide')),
            ),
          ),
        );
        final gesture = await tester.startGesture(tester.getCenter(find.text('Slide')));

        // Act
        await gesture.moveBy(const Offset(0, 80));
        await gesture.up();

        // Assert
        expect(latestTaps(), isEmpty);
      },
    );

    testScenario(
      description: 'a right click is no tap, a left click is one',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(
          scenarioApp(
            Center(
              child: TextButton(onPressed: () {}, child: const Text('Click')),
            ),
          ),
        );
        final center = tester.getCenter(find.text('Click'));

        // Act
        final right = await tester.startGesture(center, kind: PointerDeviceKind.mouse, buttons: kSecondaryMouseButton);
        await right.up();
        await tester.pump(const Duration(seconds: 1));
        final left = await tester.startGesture(center, kind: PointerDeviceKind.mouse);
        await left.up();

        // Assert
        expect(latestTaps().single.kind, TapKind.tap);
      },
    );

    testScenario(
      description:
          'a short tap on a widget that only reacts to a long press is '
          'a dead tap',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(
          scenarioApp(
            Center(
              child: GestureDetector(
                onLongPress: () {},
                child: const SizedBox(width: 200, height: 200, child: ColoredBox(color: Colors.blue)),
              ),
            ),
          ),
        );

        // Act
        await tester.tapAt(tester.getCenter(find.byType(ColoredBox).last));
        await tester.pump(const Duration(seconds: 1));
        await tester.longPressAt(tester.getCenter(find.byType(ColoredBox).last));

        // Assert
        expect(latestTaps().map((tap) => tap.kind), [TapKind.deadTap, TapKind.longPress]);
      },
    );

    testScenario(
      description:
          'a tap in a row of a list names the row, the gesture of the '
          'row winning over the scroll',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(
          scenarioApp(
            ListView(
              children: [
                for (var i = 0; i < 20; i++)
                  Tracked(
                    id: AnalytikaId('row_$i'),
                    child: GestureDetector(
                      onTap: () {},
                      child: SizedBox(height: 60, child: Text('Row $i')),
                    ),
                  ),
              ],
            ),
          ),
        );

        // Act
        await tester.tap(find.text('Row 3'));

        // Assert
        expect(latestTaps().single.target.label, 'row_3');
        expect(latestTaps().single.kind, TapKind.tap);
      },
    );

    testScenario(
      description:
          'a tap that stops a fling is not recorded as a tap on the '
          'row, which never sees it',
      body: (tester) async {
        // Arrange
        var tapped = 0;
        await tester.pumpWidget(
          scenarioApp(
            Scaffold(
              body: ListView(
                children: [for (var i = 0; i < 200; i++) ListTile(title: Text('Item $i'), onTap: () => tapped++)],
              ),
            ),
          ),
        );
        await tester.fling(find.byType(ListView), const Offset(0, -400), 3000);
        await tester.pump(const Duration(milliseconds: 50));

        // Act
        await tester.tapAt(const Offset(400, 300));
        await tester.pump();

        // Assert
        expect(tapped, 0);
        expect(latestTaps(), isEmpty);
      },
    );

    testScenario(
      description: 'a tap with no navigator is kept without a screen',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: Tracked(
                id: const AnalytikaId('bare'),
                child: GestureDetector(
                  onTap: () {},
                  child: const SizedBox(width: 100, height: 100, child: ColoredBox(color: Colors.red)),
                ),
              ),
            ),
          ),
        );

        // Act
        await tester.tap(find.byType(ColoredBox));

        // Assert
        final tap = latestTaps().single;
        expect(tap.target.label, 'bare');
        expect(tap.screen, isNull);
        expect(latestVisits(), isEmpty);
      },
    );

    testScenario(
      description: 'a pointer before the app shows anything records nothing',
      body: (tester) async {
        // Arrange
        const position = Offset(10, 10);

        // Act
        await tester.tapAt(position);

        // Assert
        expect(latestTaps(), isEmpty);
      },
    );
  });

  group('rage taps', () {
    testScenario(
      description: 'one tap fewer than the rule is no rage tap',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(_blank));

        // Act
        await _tapTimes(tester: tester, positions: List.filled(3, _spot), gap: const Duration(milliseconds: 100));

        // Assert
        expect(latestRageTaps(), isEmpty);
      },
    );

    testScenario(
      description: 'exactly the count of the rule is a rage tap',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(_blank));

        // Act
        await _tapTimes(tester: tester, positions: List.filled(4, _spot), gap: const Duration(milliseconds: 100));

        // Assert
        expect(latestRageTaps().single.count, 4);
      },
    );

    testScenario(
      description:
          'four taps spread over one and a half seconds are no rage '
          'tap',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(_blank));
        await _tapTimes(tester: tester, positions: List.filled(3, _spot), gap: const Duration(milliseconds: 500));

        // Act
        await tapAndWait(tester: tester, position: _spot);

        // Assert
        expect(latestRageTaps(), isEmpty);
      },
    );

    testScenario(
      description:
          'a burst ending on the last microsecond of the window is a '
          'rage tap',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(_blank));
        await _tapTimes(tester: tester, positions: List.filled(3, _spot), gap: const Duration(milliseconds: 333));
        await tester.pump(const Duration(milliseconds: 1));

        // Act
        await tapAndWait(tester: tester, position: _spot);

        // Assert
        expect(latestRageTaps().single.count, 4);
      },
    );

    testScenario(
      description: 'a burst one millisecond over the window is no rage tap',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(_blank));
        await _tapTimes(tester: tester, positions: List.filled(3, _spot), gap: const Duration(milliseconds: 333));
        await tester.pump(const Duration(milliseconds: 2));

        // Act
        await tapAndWait(tester: tester, position: _spot);

        // Assert
        expect(latestRageTaps(), isEmpty);
      },
    );

    testScenario(
      description: 'taps exactly at the radius from the first are a rage tap',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(_blank));

        // Act
        await _tapTimes(
          tester: tester,
          positions: const [_spot, Offset(140, 100), Offset(100, 140), _spot],
          gap: const Duration(milliseconds: 100),
        );

        // Assert
        expect(latestRageTaps().single.count, 4);
      },
    );

    testScenario(
      description: 'a tap just past the radius starts a new burst',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(_blank));

        // Act
        await _tapTimes(
          tester: tester,
          positions: const [_spot, _spot, _spot, Offset(140.5, 100)],
          gap: const Duration(milliseconds: 100),
        );

        // Assert
        expect(latestRageTaps(), isEmpty);
      },
    );

    testScenario(
      description:
          'a burst that goes on past the rule is counted once, at the '
          'count of the rule',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(_blank));

        // Act
        await _tapTimes(tester: tester, positions: List.filled(9, _spot), gap: const Duration(milliseconds: 50));

        // Assert
        expect(latestRageTaps().single.count, 4);
      },
    );

    testScenario(
      description:
          'a burst across a change of screen is recorded on the screen '
          'of the tap that completes it',
      body: (tester) async {
        // Arrange
        final navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigator,
            navigatorObservers: [AnalytikaNavigatorObserver()],
            home: _blank,
            routes: {'/next': (_) => _blank},
          ),
        );
        await _tapTimes(tester: tester, positions: const [_spot, _spot], gap: const Duration(milliseconds: 50));
        unawaited(navigator.currentState!.pushNamed('/next'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        // Act
        await _tapTimes(tester: tester, positions: const [_spot, _spot], gap: const Duration(milliseconds: 50));

        // Assert
        expect(latestRageTaps().single.screen, const ScreenName('/next'));
        expect(latestTaps().map((tap) => tap.screen?.value), ['/', '/', '/next', '/next']);
      },
    );
  });

  group('scroll', () {
    testScenario(
      description:
          'a horizontal list inside a vertical one leaves the scroll '
          'of the screen alone',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(
          scenarioApp(
            ListView(
              children: [
                SizedBox(height: 100, child: _list(count: 30, axis: Axis.horizontal)),
                for (var i = 0; i < 40; i++) SizedBox(height: 50, child: Text('$i')),
              ],
            ),
          ),
        );

        // Act
        await tester.drag(find.text('0').first, const Offset(-600, 0));
        await tester.pumpAndSettle();

        // Assert
        expect(latestVisits().single.maxScrollPercent, isNull);
      },
    );

    testScenario(
      description: 'a vertical drag on the same screen then gives its scroll',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(
          scenarioApp(
            ListView(
              children: [
                SizedBox(height: 100, child: _list(count: 30, axis: Axis.horizontal)),
                for (var i = 0; i < 40; i++) SizedBox(height: 50, child: Text('row $i')),
              ],
            ),
          ),
        );
        await tester.drag(find.text('0').first, const Offset(-600, 0));
        await tester.pumpAndSettle();

        // Act
        await tester.drag(find.text('row 3'), const Offset(0, -500));
        await tester.pumpAndSettle();

        // Assert
        expect(latestVisits().single.maxScrollPercent, greaterThan(0));
      },
    );

    testScenario(
      description: 'a horizontal page view gives no scroll',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(PageView(children: [for (var i = 0; i < 5; i++) Text('Page $i')])));

        // Act
        await tester.drag(find.text('Page 0'), const Offset(-500, 0));
        await tester.pumpAndSettle();

        // Assert
        expect(latestVisits().single.maxScrollPercent, isNull);
      },
    );

    testScenario(
      description:
          'a vertical list inside a vertical list gives the scroll of '
          'the inner one, the list last touched',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(
          scenarioApp(
            ListView(
              children: [
                SizedBox(height: 300, child: _list(count: 10)),
                for (var i = 0; i < 40; i++) SizedBox(height: 50, child: Text('row $i')),
              ],
            ),
          ),
        );

        // Act
        await tester.drag(find.text('0').first, const Offset(0, -2000));
        await tester.pumpAndSettle();

        // Assert
        expect(latestVisits().single.maxScrollPercent, 100);
      },
    );
  });

  group('start and stop', () {
    testScenario(
      description: 'stopping before starting, and twice, does nothing',
      body: (tester) async {
        // Arrange
        AnalytikaApp.stop();

        // Act
        AnalytikaApp.stop();
        AnalytikaApp.start();
        AnalytikaApp.stop();
        AnalytikaApp.stop();

        // Assert
        expect(AnalytikaApp.isRunning.value, isFalse);
      },
      isCapturing: false,
    );

    testScenario(
      description: 'a capture restarted many times records each tap once',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(_blank));
        for (var i = 0; i < 5; i++) {
          AnalytikaApp.stop();
          AnalytikaApp.start();
        }

        // Act
        await tester.tapAt(_spot);

        // Assert
        expect(latestTaps(), hasLength(1));
      },
    );

    testScenario(
      description: 'a restart forgets the burst in progress',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(scenarioApp(_blank));
        await _tapTimes(tester: tester, positions: const [_spot, _spot, _spot], gap: const Duration(milliseconds: 50));
        AnalytikaApp.stop();
        AnalytikaApp.start();

        // Act
        await tapAndWait(tester: tester, position: _spot);

        // Assert
        expect(latestRageTaps(), isEmpty);
      },
    );
  });

  group('privacy', () {
    testScenario(
      description: 'what is typed in a text field is never recorded',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(
          scenarioApp(
            const Scaffold(
              body: Tracked(
                id: AnalytikaId('password'),
                child: TextField(decoration: InputDecoration(labelText: 'Password')),
              ),
            ),
          ),
        );
        await tester.tap(find.byType(TextField));
        await tester.enterText(find.byType(TextField), 'hunter2-secret');
        await tester.tap(find.byType(TextField));

        // Act
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();

        // Assert
        final focus = latestInteractions().whereType<FieldFocusInteraction>().single;
        expect(focus.field.label, 'password');
        expect(everythingRecorded(), isNot(contains('hunter2')));
        expect(rawRows('analytika_interactions').toString(), isNot(contains('hunter2')));
      },
    );

    testScenario(
      description:
          'a text field without a Tracked is named by its label, never '
          'by its text',
      body: (tester) async {
        // Arrange
        await tester.pumpWidget(
          scenarioApp(
            const Scaffold(
              body: TextField(decoration: InputDecoration(labelText: 'Email')),
            ),
          ),
        );
        await tester.enterText(find.byType(TextField), 'jane@example.com');

        // Act
        await tester.tap(find.byType(TextField));

        // Assert
        expect(latestTaps().last.target.label, 'Email');
        expect(everythingRecorded(), isNot(contains('jane@example.com')));
      },
    );
  });
}
