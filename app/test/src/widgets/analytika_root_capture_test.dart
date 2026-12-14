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
import 'package:fiber_app_analytika/fiber_app_analytika.dart';
import 'package:fiber_app_analytika/src/capture/tap/rage_tap_options.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/analytika_harness.dart';
import '../../support/recorded.dart';
import '../../support/recording_harness.dart';

void main() {
  const pay = AnalytikaId('pay');

  List<TapInteraction> taps() => currentInteractions().whereType<TapInteraction>().toList();

  Widget screen(Widget body) => trackedApp(
    home: Scaffold(body: Center(child: body)),
  );

  testAnalytika(
    description: 'a tap on a tracked widget is named by its id',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        screen(
          Tracked(
            id: pay,
            child: FilledButton(onPressed: () {}, child: const Text('Pay')),
          ),
        ),
      );

      // Act
      await tester.tap(find.text('Pay'));

      // Assert
      final tap = taps().single;
      expect(tap.kind, TapKind.tap);
      expect(tap.target, const AnalytikaTarget(label: 'pay', source: TargetSource.id));
      expect(tap.screen, const ScreenName('/'));
    },
  );

  testAnalytika(
    description: 'a tap without an id is named by the value of its key',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        screen(ElevatedButton(key: const ValueKey('checkout'), onPressed: () {}, child: const Text('Checkout'))),
      );

      // Act
      await tester.tap(find.text('Checkout'));

      // Assert
      expect(taps().single.target, const AnalytikaTarget(label: 'checkout', source: TargetSource.key));
    },
  );

  testAnalytika(
    description: 'a tap without an id nor a key is named by its semantics',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        screen(
          Semantics(
            label: 'Add to cart',
            child: IconButton(onPressed: () {}, icon: const Icon(Icons.add_shopping_cart)),
          ),
        ),
      );

      // Act
      await tester.tap(find.byType(IconButton));

      // Assert
      expect(taps().single.target, const AnalytikaTarget(label: 'Add to cart', source: TargetSource.semantics));
    },
  );

  testAnalytika(
    description: 'a tap on an unnamed widget is named by its type',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(screen(OutlinedButton(onPressed: () {}, child: const Text('More'))));

      // Act
      await tester.tap(find.text('More'));

      // Assert
      expect(taps().single.target, const AnalytikaTarget(label: 'OutlinedButton', source: TargetSource.type));
    },
  );

  testAnalytika(
    description: 'a tap on nothing interactive is a dead tap',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(screen(const Text('Free delivery')));

      // Act
      await tester.tap(find.text('Free delivery'));

      // Assert
      final tap = taps().single;
      expect(tap.kind, TapKind.deadTap);
      expect(tap.target.label, 'Text');
    },
  );

  testAnalytika(
    description: 'a tap on a disabled button is a dead tap',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(screen(const FilledButton(onPressed: null, child: Text('Pay'))));

      // Act
      await tester.tap(find.text('Pay'), warnIfMissed: false);

      // Assert
      expect(taps().single.kind, TapKind.deadTap);
    },
  );

  testAnalytika(
    description: 'the position of a tap is relative to the app',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(screen(const Text('Middle')));

      // Act
      await tester.tapAt(const Offset(200, 150));

      // Assert
      final tap = taps().single;
      expect(tap.x, 0.25);
      expect(tap.y, 0.25);
    },
  );

  testAnalytika(
    description: 'a long press is told apart',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        screen(
          Tracked(
            id: pay,
            child: InkWell(onLongPress: () {}, child: const Text('Hold')),
          ),
        ),
      );

      // Act
      await tester.longPress(find.text('Hold'));

      // Assert
      expect(taps().single.kind, TapKind.longPress);
    },
  );

  testAnalytika(
    description: 'a second quick tap at the same place is a double tap',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        screen(
          Tracked(
            id: pay,
            child: GestureDetector(onDoubleTap: () {}, child: const Text('Zoom')),
          ),
        ),
      );

      // Act
      await tester.tap(find.text('Zoom'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Zoom'));
      await tester.pumpAndSettle();

      // Assert
      expect(taps().map((tap) => tap.kind), [TapKind.tap, TapKind.doubleTap]);
    },
  );

  testAnalytika(
    description: 'a burst of taps at the same place is one rage tap',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(screen(const Text('Loading')));

      // Act
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.text('Loading'));
        await tester.pump(const Duration(milliseconds: 150));
      }

      // Assert
      final rage = currentInteractions().whereType<RageTapInteraction>().single;
      expect(rage.count, 3);
      expect(rage.target.label, 'Text');
      expect(taps(), hasLength(5));
    },
    rageTaps: const RageTapOptions(taps: 3),
  );

  testAnalytika(
    description: 'taps spread in time are not rage taps',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(screen(const Text('Loading')));

      // Act
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.text('Loading'));
        await tester.pump(const Duration(seconds: 2));
      }

      // Assert
      expect(currentInteractions().whereType<RageTapInteraction>(), isEmpty);
    },
  );

  testAnalytika(
    description: 'nothing is recorded while no session runs',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(screen(const Text('Free delivery')));

      // Act
      await tester.tap(find.text('Free delivery'));

      // Assert
      expect(AnalytikaLink.session, isNull);
      expect(recordedSessionCount(), 0);
    },
    isSessionStarted: false,
  );

  testAnalytika(
    description: 'the time in a text field is kept, never its text',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        screen(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Tracked(id: AnalytikaId('email'), child: TextField()),
              TextButton(onPressed: () {}, child: const Text('Next')),
            ],
          ),
        ),
      );
      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'secret@example.com');
      await tester.pump(const Duration(seconds: 4));

      // Act
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();

      // Assert
      final focus = currentInteractions().whereType<FieldFocusInteraction>().single;
      expect(focus.field, const AnalytikaTarget(label: 'email', source: TargetSource.id));
      expect(focus.duration, greaterThanOrEqualTo(const Duration(seconds: 4)));
      expect(everythingRecorded(), isNot(contains('secret')));
    },
  );

  testAnalytika(
    description: 'a field without an id is named by its label',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(screen(const TextField(decoration: InputDecoration(labelText: 'Coupon'))));
      await tester.tap(find.byType(TextField));
      await tester.pump();

      // Act
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();

      // Assert
      final focus = currentInteractions().whereType<FieldFocusInteraction>().single;
      expect(focus.field, const AnalytikaTarget(label: 'Coupon', source: TargetSource.semantics));
    },
  );

  testAnalytika(
    description: 'a form left after it started is abandoned at its field',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        trackedApp(
          home: Builder(
            builder: (context) =>
                TextButton(onPressed: () => Navigator.of(context).pushNamed('/sign-up'), child: const Text('Sign up')),
          ),
          routes: {
            '/sign-up': (_) => const Scaffold(
              body: TrackedForm(
                id: AnalytikaId('sign_up'),
                child: Column(
                  children: [
                    Tracked(id: AnalytikaId('email'), child: TextField()),
                    Tracked(id: AnalytikaId('password'), child: TextField()),
                  ],
                ),
              ),
            ),
          },
        ),
      );
      await tester.tap(find.text('Sign up'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField).first);
      await tester.pump();
      await tester.tap(find.byType(TextField).last);
      await tester.pump();

      // Act
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      // Assert
      final interactions = currentInteractions();
      final started = interactions.whereType<FormStartedInteraction>().single;
      final abandoned = interactions.whereType<FormAbandonedInteraction>().single;
      expect(started.form, const AnalytikaId('sign_up'));
      expect(started.screen, const ScreenName('/sign-up'));
      expect(abandoned.lastField, const AnalytikaTarget(label: 'password', source: TargetSource.id));
    },
  );

  testAnalytika(
    description: 'a submitted form is not abandoned',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        screen(
          TrackedForm(
            id: const AnalytikaId('coupon'),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TextField(),
                Builder(
                  builder: (context) =>
                      TextButton(onPressed: () => TrackedForm.submitted(context), child: const Text('Apply')),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TextField));
      await tester.pump();

      // Act
      await tester.tap(find.text('Apply'));
      await tester.pumpWidget(screen(const Text('Done')));

      // Assert
      final interactions = currentInteractions();
      expect(interactions.whereType<FormSubmittedInteraction>(), hasLength(1));
      expect(interactions.whereType<FormAbandonedInteraction>(), isEmpty);
    },
  );

  testAnalytika(
    description: 'a change of tab is recorded',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        trackedApp(
          home: const DefaultTabController(
            length: 3,
            child: TrackedTabs(
              id: AnalytikaId('catalog'),
              child: Scaffold(
                appBar: TabBar(
                  tabs: [
                    Tab(text: 'New'),
                    Tab(text: 'Sales'),
                    Tab(text: 'All'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      // Act
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();

      // Assert
      final change = currentInteractions().whereType<TabChangedInteraction>().single;
      expect(change.tabs, const AnalytikaId('catalog'));
      expect(change.index, 2);
    },
  );

  testAnalytika(
    description: 'the deepest scroll of a screen is kept',
    body: (tester) async {
      // Arrange
      await tester.pumpWidget(
        trackedApp(
          home: Scaffold(
            body: ListView(children: [for (var i = 0; i < 40; i++) SizedBox(height: 50, child: Text('$i'))]),
          ),
        ),
      );

      // Act
      await tester.drag(find.byType(ListView), const Offset(0, -700));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await tester.pumpAndSettle();

      // Assert
      final scroll = currentVisits().single.maxScrollPercent;
      expect(scroll, greaterThan(40));
      expect(scroll, lessThan(100));
      expect(taps(), isEmpty);
    },
  );
}
