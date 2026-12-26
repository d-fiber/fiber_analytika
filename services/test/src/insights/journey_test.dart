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

import '../../support/analytika_matchers.dart';
import '../../support/insight_harness.dart';
import '../../support/read_harness.dart' show Heard, settle;

/// The steps of [journeys], each joined by `>`.
List<String> _paths(List<Journey> journeys) =>
    journeys.map((journey) => journey.steps.map((step) => step.value).join('>')).toList();

/// Three sessions: two through the list to an item, one to the search.
void _threeSessions() {
  walk(['/', '/list', '/item']);
  newSession();
  walk(['/', '/list', '/item']);
  newSession();
  walk(['/', '/search']);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testInsight(
    description: 'no visit gives no journey',
    body: () async {
      // Arrange
      await launch();

      // Act
      final journeys = Analytika.reports.journeys(const JourneyQuery()).value;

      // Assert
      expect(journeys, isEmpty);
    },
  );

  testInsight(
    description:
        'the journeys are ranked by the sessions that went through '
        'them',
    body: () async {
      // Arrange
      await launch();
      _threeSessions();

      // Act
      final journeys = Analytika.reports.journeys(const JourneyQuery(length: 2)).value;

      // Assert
      expect(_paths(journeys).take(2), ['/>/list', '/list>/item']);
      expect(journeys.first.sessions, 2);
      expect(journeys.first.occurrences, 2);
      expect(journeys.last.steps, [const ScreenName('/'), const ScreenName('/search')]);
    },
  );

  testInsight(
    description: 'the share counts the sessions that visited a screen',
    body: () async {
      // Arrange
      await launch();
      _threeSessions();

      // Act
      final journeys = Analytika.reports.journeys(const JourneyQuery()).value;

      // Assert
      expect(_paths(journeys), ['/>/list>/item']);
      expect(journeys.single.share, closeTo(2 / 3, 1e-9));
    },
  );

  testInsight(
    description: 'a screen visited twice in a row counts once',
    body: () async {
      // Arrange
      await launch();
      walk(['/', '/', '/list', '/list', '/item']);

      // Act
      final journeys = Analytika.reports.journeys(const JourneyQuery()).value;

      // Assert
      expect(_paths(journeys), ['/>/list>/item']);
    },
  );

  testInsight(
    description: 'a loop counts each time but its session once',
    body: () async {
      // Arrange
      await launch();
      walk(['/a', '/b', '/a', '/b']);

      // Act
      final journeys = Analytika.reports.journeys(const JourneyQuery(length: 2)).value;

      // Assert
      final ab = journeys.firstWhere((journey) => _paths([journey]).single == '/a>/b');
      expect(ab.occurrences, 2);
      expect(ab.sessions, 1);
      expect(ab.share, 1);
    },
  );

  testInsight(
    description: 'from keeps the journeys that start at a screen',
    body: () async {
      // Arrange
      await launch();
      _threeSessions();

      // Act
      final journeys = Analytika.reports.journeys(const JourneyQuery(length: 2, from: ScreenName('/list'))).value;

      // Assert
      expect(_paths(journeys), ['/list>/item']);
    },
  );

  testInsight(
    description: 'a journey longer than every path gives nothing',
    body: () async {
      // Arrange
      await launch();
      _threeSessions();

      // Act
      final journeys = Analytika.reports.journeys(const JourneyQuery(length: JourneyQuery.maxLength)).value;

      // Assert
      expect(journeys, isEmpty);
    },
  );

  testInsight(
    description: 'a journey of one screen counts the sessions of each screen',
    body: () async {
      // Arrange
      await launch();
      _threeSessions();

      // Act
      final journeys = Analytika.reports.journeys(const JourneyQuery(length: 1)).value;

      // Assert
      expect(_paths(journeys).first, '/');
      expect(journeys.first.sessions, 3);
    },
  );

  testInsight(
    description: 'the limit keeps the first journeys, and 0 none',
    body: () async {
      // Arrange
      await launch();
      _threeSessions();

      // Act
      final one = Analytika.reports.journeys(const JourneyQuery(length: 2, limit: 1)).value;
      final none = Analytika.reports.journeys(const JourneyQuery(length: 2, limit: 0)).value;

      // Assert
      expect(_paths(one), ['/>/list']);
      expect(none, isEmpty);
    },
  );

  testInsight(
    description: 'a query out of bounds is an invalid query',
    body: () async {
      // Arrange
      await launch();

      // Act
      AnalytikaObservable<List<Journey>> read(JourneyQuery query) => Analytika.reports.journeys(query);

      // Assert
      expect(() => read(const JourneyQuery(length: 0)).value, throwsAnalytika(AnalytikaErrorCode.invalidQuery));
      expect(
        () => read(const JourneyQuery(length: JourneyQuery.maxLength + 1)).value,
        throwsAnalytika(AnalytikaErrorCode.invalidQuery),
      );
      expect(() => read(const JourneyQuery(limit: -1)).value, throwsAnalytika(AnalytikaErrorCode.invalidQuery));
    },
  );

  testInsight(
    description: 'the next and previous screens of a screen are counted',
    body: () async {
      // Arrange
      await launch();
      _threeSessions();
      newSession();
      walk(['/list', '/list', '/item']);

      // Act
      final next = Analytika.reports.nextScreens(const ScreenName('/')).value;
      final previous = Analytika.reports.previousScreens(const ScreenName('/item')).value;

      // Assert
      expect(next.map((move) => move.screen.value), ['/list', '/search']);
      expect(next.first.count, 2);
      expect(next.first.share, closeTo(2 / 3, 1e-9));
      expect(previous.single.screen, const ScreenName('/list'));
      expect(previous.single.count, 3);
      expect(previous.single.share, 1);
    },
  );

  testInsight(
    description: 'a screen never visited has no next nor previous screen',
    body: () async {
      // Arrange
      await launch();
      _threeSessions();

      // Act
      final next = Analytika.reports.nextScreens(const ScreenName('/none')).value;
      final previous = Analytika.reports.previousScreens(const ScreenName('/')).value;

      // Assert
      expect(next, isEmpty);
      expect(previous, isEmpty);
    },
  );

  testInsight(
    description: 'the session of a killed run keeps its journey',
    body: () async {
      // Arrange
      await launch();
      walk(['/', '/pay']);
      await killAndRelaunch();

      // Act
      final journeys = Analytika.reports.journeys(const JourneyQuery(length: 2)).value;

      // Assert
      expect(_paths(journeys), contains('/>/pay'));
    },
  );

  testInsight(
    description: 'the stream adds a journey when a visit starts, not on a tap',
    body: () async {
      // Arrange
      await launch();
      walk(['/', '/list']);
      final heard = Heard(Analytika.reports.journeys(const JourneyQuery(length: 2)).stream);
      await settle();

      // Act
      tap();
      await settle();
      show(screen: '/item');
      await settle();

      // Assert
      expect(heard.values.map(_paths), [
        ['/>/list'],
        ['/>/list', '/list>/item'],
      ]);
      await heard.cancel();
    },
  );
}
