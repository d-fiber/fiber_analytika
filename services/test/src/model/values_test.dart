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

import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _at = DateTime.utc(2026, 11, 30, 9);

/// A number the compiler cannot fold, so each value is built anew.
final int _one = int.parse('1');

const ScreenName _cart = ScreenName('/cart');

const SessionId _session = SessionId(1);

AnalytikaTarget _pay() => AnalytikaTarget(label: 'Pay $_one', source: TargetSource.id);

void _expectEqual(Object Function() build) {
  final first = build();
  final second = build();
  expect(identical(first, second), isFalse);
  expect(first, second);
  expect(first.hashCode, second.hashCode);
}

void main() {
  test('every interaction writes its kind and its fields in its JSON', () {
    // Arrange
    final interactions = <AnalytikaInteraction>[
      TapInteraction(id: _one, sessionId: _session, at: _at, kind: TapKind.tap, target: _pay(), x: 1, y: 2),
      RageTapInteraction(id: _one, sessionId: _session, at: _at, target: _pay(), x: 1, y: 2, count: 4),
      FieldFocusInteraction(id: _one, sessionId: _session, at: _at, field: _pay(), duration: Duration.zero),
      FormStartedInteraction(id: _one, sessionId: _session, at: _at, form: const AnalytikaId('checkout')),
      FormSubmittedInteraction(id: _one, sessionId: _session, at: _at, form: const AnalytikaId('checkout')),
      FormAbandonedInteraction(
        id: _one,
        sessionId: _session,
        at: _at,
        form: const AnalytikaId('checkout'),
        lastField: _pay(),
      ),
      OverlayOpenedInteraction(
        id: _one,
        sessionId: _session,
        at: _at,
        overlay: const ScreenName('confirm'),
        kind: OverlayKind.dialog,
      ),
      OverlayClosedInteraction(
        id: _one,
        sessionId: _session,
        at: _at,
        overlay: const ScreenName('confirm'),
        kind: OverlayKind.dialog,
        dismissal: OverlayDismissal.button,
        openFor: const Duration(seconds: 2),
      ),
      TabChangedInteraction(id: _one, sessionId: _session, at: _at, tabs: const AnalytikaId('tabs'), index: 2),
      SearchInteraction(id: _one, sessionId: _session, at: _at, queryLength: 3, resultCount: 9),
      ErrorShownInteraction(id: _one, sessionId: _session, at: _at, error: const AnalytikaId('offline')),
      RetryInteraction(id: _one, sessionId: _session, at: _at, action: const AnalytikaId('reload'), screen: _cart),
    ];

    // Act
    final kinds = [for (final interaction in interactions) interaction.toJson()['kind']];

    // Assert
    expect(kinds, [
      'tap',
      'rageTap',
      'fieldFocus',
      'formStarted',
      'formSubmitted',
      'formAbandoned',
      'overlayOpened',
      'overlayClosed',
      'tabChanged',
      'search',
      'errorShown',
      'retry',
    ]);
    expect(interactions.last.toJson()['screen'], '/cart');
  });

  test('two replay steps with the same content are equal', () {
    // Arrange
    final builds = <ReplayEvent Function()>[
      () => ReplayScreenEntered(at: _at, screen: _cart, arrival: ScreenArrival.push),
      () => ReplayScreenLeft(at: _at, screen: _cart, exit: ScreenExit.back),
      () => ReplayTap(at: _at, kind: TapKind.tap, x: 1, y: 2, target: _pay()),
      () => ReplayRageTap(at: _at, taps: 4, x: 1, y: 2, target: _pay()),
      () => ReplayScroll(at: _at, scrollable: const ScrollableName('list'), depth: 40),
      () => ReplaySectionSeen(at: _at, section: const SectionName('total')),
      () => ReplayFieldFocus(at: _at, field: _pay(), duration: const Duration(seconds: 1)),
      () => ReplayErrorsShown(at: _at, count: _one),
      () => ReplayLifecycle(at: _at, isForeground: false),
      () => ReplayTruncated(at: _at, dropped: _one),
    ];

    // Act
    final types = [for (final build in builds) build().type];

    // Assert
    expect(types, [
      'screenEntered',
      'screenLeft',
      'tap',
      'rageTap',
      'scroll',
      'sectionSeen',
      'fieldFocus',
      'errorsShown',
      'lifecycle',
      'truncated',
    ]);
    builds.forEach(_expectEqual);
    expect(builds.first(), isNot(builds[1]()));
  });

  test('every change of a run reads back from what is stored and writes its JSON', () {
    // Arrange
    final stored = <String, String>{
      'network': 'wifi:online',
      'batteryLevel': '80',
      'charging': 'true',
      'powerSaving': 'false',
      'thermal': 'nominal',
      'lifecycle': 'foreground',
      'timeZone': '60|Europe/Paris',
      'clock': '120',
      'locales': 'fr-FR,en-US',
    };

    // Act
    final changes = [
      for (final entry in stored.entries) RunChange.fromStored(kind: entry.key, value: entry.value, at: _at)!,
    ];

    // Assert
    expect([for (final change in changes) change.storedKind], stored.keys);
    expect([for (final change in changes) change.storedValue], stored.values);
    expect([for (final change in changes) change.toJson()['kind']], stored.keys);
    expect(RunChange.fromStored(kind: 'unknown', value: '', at: _at), isNull);
    expect(RunChange.fromStored(kind: 'batteryLevel', value: 'full', at: _at), isNull);
  });

  test('the statistics of a screen and of a section give their averages', () {
    // Arrange
    final stats = ScreenStats(
      screen: _cart,
      visits: 2,
      visibleTime: const Duration(seconds: 10),
      taps: _one,
      deadTaps: 0,
      rageTaps: 0,
      snackBars: 0,
      fieldErrors: 0,
      sectionsSeen: 0,
      exits: const {ScreenExit.back: 2},
    );
    final section = SectionStats(
      section: const SectionName('total'),
      visits: 4,
      shownVisits: 2,
      seenVisits: _one,
      visibleTime: const Duration(seconds: 6),
    );

    // Act
    final average = stats.averageVisibleTime;

    // Assert
    expect(average, const Duration(seconds: 5));
    expect(ScreenStats.none(_cart).averageVisibleTime, isNull);
    expect(section.seenRate, 0.25);
    expect(section.averageVisibleTime, const Duration(seconds: 3));
    expect(
      const SectionStats(
        section: SectionName('x'),
        visits: 0,
        shownVisits: 0,
        seenVisits: 0,
        visibleTime: Duration.zero,
      ).seenRate,
      0,
    );
  });

  test('the values of the reports compare by their content', () {
    // Arrange
    final builds = <Object Function()>[
      () => ScreenStats.none(ScreenName('/cart$_one')),
      () => SectionStats(
        section: const SectionName('total'),
        visits: _one,
        shownVisits: 0,
        seenVisits: 0,
        visibleTime: Duration.zero,
      ),
      () => ScreenPerformance(screen: _cart, visits: _one, frames: 0, jankyFrames: 0, errors: 0, retries: 0),
      () => FrustrationScore(rageTaps: _one, deadTaps: 0, errors: 0, quickBacks: 0, pingPongs: 0),
      () => SectionVisit(
        section: const SectionName('total'),
        firstVisibleAt: Duration.zero,
        visibleTime: Duration(seconds: _one),
      ),
      () => Journey(steps: const [_cart], sessions: _one, occurrences: 1, share: 1),
      () => ExitScreen(screen: _cart, sessions: _one, share: 1, endings: const {}),
      () => TapBreadcrumb(at: _at, kind: TapKind.tap, target: _pay()),
      () => JourneyQuery(length: _one + 1),
      () => ScreenTransition(screen: _cart, count: _one, share: 1),
      () => ScrollDepth(scrollable: const ScrollableName('list'), percent: _one),
      () => EventPageRequest(size: _one),
      () => EventCursor(_one),
      () => EventQuery(limit: _one),
      () => SessionQuery(limit: _one),
      () =>
          Funnel(steps: [FunnelStep.screen(ScreenName('/a$_one')), const FunnelStep.event(AnalytikaEventName('paid'))]),
      () => FunnelReport(
        funnel: const Funnel(steps: [FunnelStep.tap(AnalytikaId('pay'))]),
        sessions: _one,
        steps: [
          FunnelStepReport(step: const FunnelStep.tap(AnalytikaId('pay')), reached: _one, dropOff: 0, conversion: 1),
        ],
      ),
    ];

    // Act
    final values = [for (final build in builds) build()];

    // Assert
    expect(values, hasLength(builds.length));
    builds.forEach(_expectEqual);
    expect(
      [
        for (final step in const [
          FunnelStep.screen(_cart),
          FunnelStep.event(AnalytikaEventName('paid')),
          FunnelStep.tap(AnalytikaId('pay')),
        ])
          step.label,
      ],
      ['screen /cart', 'event paid', 'tap pay'],
    );
  });
  test('a frustration score writes its points in its JSON', () {
    // Arrange
    final score = FrustrationScore(rageTaps: _one, deadTaps: 0, errors: 0, quickBacks: 0, pingPongs: 0);

    // Act
    final json = score.toJson();

    // Assert
    expect(json['rageTaps'], 1);
    expect(json['points'], score.points);
    expect(score.points, greaterThan(0));
  });

  test('two pages of events with the same events are equal', () {
    // Arrange
    EventPage page() => EventPage(
      events: [
        RecordedEvent(id: _one, sessionId: _session, name: const AnalytikaEventName('paid'), at: _at, fields: const {}),
      ],
    );

    // Act
    final first = page();

    // Assert
    expect(first, page());
    expect(first.hashCode, page().hashCode);
    expect(first, isNot(const EventPage(events: [])));
  });
}
