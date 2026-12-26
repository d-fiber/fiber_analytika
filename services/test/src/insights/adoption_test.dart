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
import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/insight_harness.dart';
import '../../support/read_harness.dart' show Heard, settle;
import '../../support/seed_screens.dart';

const AnalytikaTarget _pay = AnalytikaTarget(label: 'pay', source: TargetSource.id);

const AnalytikaTarget _filter = AnalytikaTarget(label: 'filter', source: TargetSource.key);

/// The adoption now.
List<FeatureAdoption> _adoption() => Analytika.reports.adoption.value;

/// Shows [section] long enough on the visit on top to be seen.
void _see(String section) {
  wait(SectionOptions.defaultSeenAfter);
  seedSections([SectionName(section)]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testInsight(
    description: 'nothing used gives no feature',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');

      // Act
      final adoption = _adoption();

      // Assert
      expect(adoption, isEmpty);
    },
  );

  testInsight(
    description: 'a tap on a tracked id or a key is a feature used',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');

      // Act
      tap(target: _pay);
      tap(target: _filter, kind: InteractionKind.longPress);

      // Assert
      final adoption = _adoption();
      expect(
        {for (final feature in adoption) feature.name.value: feature.kind},
        {'pay': FeatureKind.trackedId, 'filter': FeatureKind.key},
      );
      expect(adoption.first.uses, 1);
      expect(adoption.first.firstUsedAt, insightTime.now);
    },
  );

  testInsight(
    description: 'a dead tap, a semantics label or a type is no feature',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');

      // Act
      tap(target: _pay, kind: InteractionKind.deadTap);
      tap(
        target: const AnalytikaTarget(label: 'Pay 12 euros', source: TargetSource.semantics),
      );
      tap();

      // Assert
      expect(_adoption(), isEmpty);
    },
  );

  testInsight(
    description: 'a section seen is a feature used',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');

      // Act
      _see('offers');

      // Assert
      final section = _adoption().single;
      expect(section.kind, FeatureKind.section);
      expect(section.name, const FeatureName('offers'));
      expect(section.sessions, 1);
    },
  );

  testInsight(
    description: 'the sessions, uses, share and times add up',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      tap(target: _pay);
      tap(target: _pay);
      newSession();
      show(screen: '/');
      newSession();
      show(screen: '/');
      wait(const Duration(minutes: 5));

      // Act
      tap(target: _pay);

      // Assert
      final pay = _adoption().single;
      expect(pay.uses, 3);
      expect(pay.sessions, 2);
      expect(pay.share, closeTo(2 / 3, 1e-9));
      expect(pay.lastUsedAt.difference(pay.firstUsedAt), const Duration(minutes: 5));
    },
  );

  testInsight(
    description: 'the most adopted feature comes first',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      tap(target: _filter);
      newSession();
      show(screen: '/');
      tap(target: _pay);

      // Act
      tap(target: _filter);

      // Assert
      expect(_adoption().map((feature) => feature.name.value), ['filter', 'pay']);
    },
  );

  testInsight(
    description: 'the adoption goes with the sessions cleared',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      tap(target: _pay);
      newSession();

      // Act
      Analytika.sessions.all.delete();

      // Assert
      expect(_adoption(), isEmpty);
    },
  );

  testInsight(
    description: 'a feature used more than 30 days ago is deleted at the next launch',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      tap(target: _pay);
      wait(const Duration(days: 31));

      // Act
      await relaunch();

      // Assert
      expect(_adoption(), isEmpty);
    },
  );

  testInsight(
    description: 'a feature used in the last 30 days is kept at the next launch',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      tap(target: _pay);
      wait(const Duration(days: 29));

      // Act
      await relaunch();

      // Assert
      expect(_adoption().single.uses, 1);
    },
  );

  testInsight(
    description: 'a retention of 7 days deletes a feature used 8 days ago at the next launch',
    body: () async {
      // Arrange
      const options = AnalytikaOptions(retentionDays: 7);
      await launch(options: options);
      show(screen: '/');
      tap(target: _pay);
      wait(const Duration(days: 8));

      // Act
      await relaunch(options: options);

      // Assert
      expect(_adoption(), isEmpty);
    },
  );

  testInsight(
    description: 'a retention of 7 days keeps a feature used 6 days ago at the next launch',
    body: () async {
      // Arrange
      const options = AnalytikaOptions(retentionDays: 7);
      await launch(options: options);
      show(screen: '/');
      tap(target: _pay);
      wait(const Duration(days: 6));

      // Act
      await relaunch(options: options);

      // Assert
      expect(_adoption().single.uses, 1);
    },
  );

  testInsight(
    description: 'the share of a feature counts the sessions kept',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      newSession(isScreenKept: true);
      wait(const Duration(days: 31));
      await relaunch();
      show(screen: '/');

      // Act
      tap(target: _pay);

      // Assert
      expect(_adoption().single.share, 1);
    },
  );

  testInsight(
    description: 'the stream adds each change of the adoption',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      final heard = Heard(Analytika.reports.adoption.stream);
      await settle();

      // Act
      tap(target: _pay);
      await settle();
      tap();
      await settle();

      // Assert
      expect(heard.values.map((adoption) => adoption.length), [0, 1]);
      await heard.cancel();
    },
  );
}
