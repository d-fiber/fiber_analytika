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

import '../../support/insight_harness.dart';
import '../../support/read_harness.dart' show Heard, settle;

/// The retention now.
RetentionReport _retention() => Analytika.reports.retention.value;

/// Moves the clock [days] calendar days forward and launches the app
/// again.
Future<void> _comeBackIn(int days) async {
  wait(Duration(days: days));
  await relaunch();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testInsight(
    description: 'the first launch is day 0, used once',
    body: () async {
      // Arrange
      await launch();

      // Act
      final retention = _retention();

      // Assert
      expect(retention.firstUsedAt, insightTime.now);
      expect(retention.dayNumber, 0);
      expect(retention.launchesToday, 1);
      expect(retention.daysUsedLast7Days, 1);
      expect(retention.daysUsedLast30Days, 1);
      expect(retention.currentStreak, 1);
      expect(retention.longestStreak, 1);
      expect(retention.launchesPerDay, 1);
      expect(retention.launchesPerWeek, 7);
      expect(retention.milestones.values, everyElement(RetentionStatus.pending));
    },
  );

  testInsight(
    description: 'each launch of the day counts, the day once',
    body: () async {
      // Arrange
      await launch();
      await relaunch();

      // Act
      await relaunch();

      // Assert
      final retention = _retention();
      expect(retention.launchesToday, 3);
      expect(retention.daysUsedLast7Days, 1);
      expect(retention.launchesPerDay, 3);
    },
  );

  testInsight(
    description: 'a new session without a new launch adds no launch',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');

      // Act
      newSession();

      // Assert
      expect(_retention().launchesToday, 1);
    },
  );

  testInsight(
    description: 'a killed run counts as a launch',
    body: () async {
      // Arrange
      await launch();

      // Act
      await killAndRelaunch();

      // Assert
      expect(_retention().launchesToday, 2);
    },
  );

  testInsight(
    description: 'the next day is day 1 and keeps the streak',
    body: () async {
      // Arrange
      await launch();

      // Act
      await _comeBackIn(1);

      // Assert
      final retention = _retention();
      expect(retention.dayNumber, 1);
      expect(retention.milestones[RetentionDay.day1], RetentionStatus.retained);
      expect(retention.hasReached(RetentionDay.day1), isTrue);
      expect(retention.hasReached(RetentionDay.day7), isFalse);
      expect(retention.currentStreak, 2);
      expect(retention.longestStreak, 2);
      expect(retention.launchesToday, 1);
      expect(retention.launchesLast7Days, 2);
      expect(retention.launchesPerDay, 1);
    },
  );

  testInsight(
    description: 'a day missed breaks the current streak, not the longest',
    body: () async {
      // Arrange
      await launch();
      await _comeBackIn(1);
      await _comeBackIn(1);

      // Act
      await _comeBackIn(2);

      // Assert
      final retention = _retention();
      expect(retention.currentStreak, 1);
      expect(retention.longestStreak, 3);
    },
  );

  testInsight(
    description: 'a streak stays current until the end of the next day',
    body: () async {
      // Arrange
      await launch();
      await _comeBackIn(1);

      // Act
      wait(const Duration(days: 1));
      final yesterday = _retention().currentStreak;
      wait(const Duration(days: 1));
      final before = _retention().currentStreak;

      // Assert
      expect(yesterday, 2);
      expect(before, 0);
    },
  );

  testInsight(
    description: 'the last 7 and 30 days count only the days in them',
    body: () async {
      // Arrange
      await launch();
      await _comeBackIn(10);
      await _comeBackIn(19);

      // Act
      await _comeBackIn(6);

      // Assert
      final retention = _retention();
      expect(retention.dayNumber, 35);
      expect(retention.daysUsedLast7Days, 2);
      expect(retention.daysUsedLast30Days, 3);
      expect(retention.launchesLast30Days, 3);
      expect(retention.launchesPerDay, closeTo(3 / 30, 1e-9));
      expect(retention.milestones[RetentionDay.day30], RetentionStatus.notRetained);
      expect(retention.hasReached(RetentionDay.day30), isTrue);
    },
  );

  testInsight(
    description: 'the days used more than 30 days ago are deleted at the next launch',
    body: () async {
      // Arrange
      await launch();
      await _comeBackIn(1);

      // Act
      await _comeBackIn(31);

      // Assert
      final retention = _retention();
      expect(retention.longestStreak, 1);
      expect(retention.dayNumber, 32);
      expect(retention.milestones[RetentionDay.day1], RetentionStatus.retained);
    },
  );

  testInsight(
    description: 'the days used in the last 30 days are kept at the next launch',
    body: () async {
      // Arrange
      await launch();
      await _comeBackIn(1);

      // Act
      await _comeBackIn(28);

      // Assert
      expect(_retention().longestStreak, 2);
    },
  );

  testInsight(
    description: 'a retention of 7 days deletes the days used 8 days ago at the next launch',
    body: () async {
      // Arrange
      const options = AnalytikaOptions(retentionDays: 7);
      await launch(options: options);
      wait(const Duration(days: 8));

      // Act
      await relaunch(options: options);

      // Assert
      final retention = _retention();
      expect(retention.launchesLast30Days, 1);
      expect(retention.daysUsedLast30Days, 1);
    },
  );

  testInsight(
    description: 'a retention of 7 days keeps the days used 6 days ago at the next launch',
    body: () async {
      // Arrange
      const options = AnalytikaOptions(retentionDays: 7);
      await launch(options: options);
      wait(const Duration(days: 6));

      // Act
      await relaunch(options: options);

      // Assert
      final retention = _retention();
      expect(retention.launchesLast30Days, 2);
      expect(retention.daysUsedLast30Days, 2);
    },
  );

  testInsight(
    description: 'clearing the sessions keeps the retention',
    body: () async {
      // Arrange
      await launch();
      await _comeBackIn(1);
      final before = _retention();

      // Act
      Analytika.sessions.all.delete();

      // Assert
      expect(_retention(), before);
    },
  );

  testInsight(
    description: 'the stream adds a value when a new day is used',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      final heard = Heard(Analytika.reports.retention.stream);
      await settle();

      // Act
      wait(const Duration(days: 1));
      newSession();
      await settle();

      // Assert
      expect(heard.values.map((value) => value.daysUsedLast7Days), [1, 2]);
      await heard.cancel();
    },
  );

  testInsight(
    description: 'the report holds counts and dates only',
    body: () async {
      // Arrange
      await launch();

      // Act
      final json = _retention().toJson();

      // Assert
      expect(json.keys, containsAll(['firstUsedAt', 'dayNumber', 'milestones']));
      expect(json['launchesToday'], 1);
    },
  );
}
