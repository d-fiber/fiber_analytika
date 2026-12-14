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
import 'package:fiber_app_analytika/src/recording/analytika_recording.dart';
import 'package:fiber_app_analytika/testing.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/insight_harness.dart';
import '../../support/recorded.dart';
import '../../support/recording_harness.dart';

/// [count] frames within the budget, one every 16 ms from [first] on.
List<FrameTiming> _smooth({required int count, Duration first = Duration.zero}) => [
  for (var i = 0; i < count; i++) frameEndingIn(after: first + Duration(milliseconds: 16 * i)),
];

/// A frame over the budget that ends [after] now.
FrameTiming _janky(Duration after) => frameEndingIn(after: after, milliseconds: 40);

/// The visit in progress.
ScreenVisit _visit() => currentVisit();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testInsight(
    description:
        'ten frames in a row within the budget make the render '
        'stable from the first of them',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');

      // Act
      addFrameTimingsForTest(_smooth(count: SlowScreen.stableFrames, first: const Duration(milliseconds: 50)));

      // Assert
      expect(_visit().stableRender, const Duration(milliseconds: 50));
    },
  );

  testInsight(
    description: 'nine frames are not stable while the visit lasts',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');

      // Act
      addFrameTimingsForTest(_smooth(count: SlowScreen.stableFrames - 1));

      // Assert
      expect(_visit().stableRender, isNull);
    },
  );

  testInsight(
    description: 'a janky frame starts the run again',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');

      // Act
      addFrameTimingsForTest([
        ..._smooth(count: 5),
        _janky(const Duration(milliseconds: 200)),
        ..._smooth(count: SlowScreen.stableFrames, first: const Duration(milliseconds: 300)),
      ]);

      // Assert
      expect(_visit().stableRender, const Duration(milliseconds: 300));
    },
  );

  testInsight(
    description: 'the frames drawn before the arrival are left out',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');

      // Act
      addFrameTimingsForTest([
        _janky(const Duration(milliseconds: -100)),
        ..._smooth(count: SlowScreen.stableFrames, first: const Duration(milliseconds: -50)),
      ]);

      // Assert
      expect(_visit().stableRender, isNull);
      expect(_visit().frames, SlowScreen.stableFrames + 1);
    },
  );

  testInsight(
    description:
        'a screen that stops drawing is stable from its last run '
        'when its visit ends',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/still');
      addFrameTimingsForTest([
        _janky(const Duration(milliseconds: 20)),
        ..._smooth(count: 3, first: const Duration(milliseconds: 120)),
      ]);

      // Act
      show(screen: '/next');

      // Assert
      final still = recordingDaos.insights.slowScreens().firstWhere(
        (screen) => screen.screen == const ScreenName('/still'),
      );
      expect(still.averageStableRender, const Duration(milliseconds: 120));
    },
  );

  testInsight(
    description: 'a visit with no frame within the budget is never stable',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/heavy');
      addFrameTimingsForTest([_janky(const Duration(milliseconds: 10))]);

      // Act
      show(screen: '/next');

      // Assert
      final heavy = recordingDaos.insights.slowScreens().firstWhere(
        (screen) => screen.screen == const ScreenName('/heavy'),
      );
      expect(heavy.averageStableRender, isNull);
      expect(heavy.slowFrames, 1);
      expect(heavy.slowFramesPerVisit, 1);
    },
  );

  testInsight(
    description: 'the slowest screen to settle comes first',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/fast');
      addFrameTimingsForTest(_smooth(count: SlowScreen.stableFrames));
      show(screen: '/slow');
      addFrameTimingsForTest(_smooth(count: SlowScreen.stableFrames, first: const Duration(milliseconds: 900)));
      show(screen: '/fast');
      addFrameTimingsForTest(_smooth(count: SlowScreen.stableFrames, first: const Duration(milliseconds: 100)));

      // Act
      show(screen: '/none');

      // Assert
      final screens = recordingDaos.insights.slowScreens();
      expect(screens.map((screen) => screen.screen.value), ['/slow', '/fast', '/none']);
      expect(screens[1].visits, 2);
      expect(screens[1].averageStableRender, const Duration(milliseconds: 50));
      expect(screens[1].worstStableRender, const Duration(milliseconds: 100));
    },
  );

  testInsight(
    description: 'no visit gives no slow screen',
    body: () async {
      // Arrange
      await launch();

      // Act
      final screens = recordingDaos.insights.slowScreens();

      // Assert
      expect(screens, isEmpty);
    },
  );

  testInsight(
    description: 'with the frames stopped nothing is measured',
    body: () async {
      // Arrange
      await launch();
      show(screen: '/');
      AnalytikaRecording.isRecordingFrames = false;

      // Act
      addFrameTimingsForTest(_smooth(count: SlowScreen.stableFrames));

      // Assert
      expect(_visit().stableRender, isNull);
      expect(_visit().frames, 0);
      AnalytikaRecording.isRecordingFrames = true;
    },
  );
}
