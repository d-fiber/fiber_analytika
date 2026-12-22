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

import 'package:fiber_services_analytika/src/track/analytika_sent.dart';
import 'package:fiber_services_analytika/src/track/analytika_track.dart';
import 'package:fiber_services_analytika/src/track/track_capture.dart';
import 'package:meta/meta.dart';

/// Keeps in memory what the events of the `@Analytics` groups are sent
/// with from now on, and forgets what was kept before, so that a test
/// reads it back with `sent`, with or without `Analytika.initialize()`.
///
/// `startAnalytikaForTest` and `FiberServicesTestBed.start` call it: a test
/// calls it alone only when it starts neither.
///
/// ```dart
/// setUp(captureTracksForTest);
/// tearDown(stopCapturingTracksForTest);
/// ```
@visibleForTesting
void captureTracksForTest() => TrackCapture.instance.start();

/// Stops keeping what the events are sent with, and forgets it.
@visibleForTesting
void stopCapturingTracksForTest() => TrackCapture.instance.stop();

/// What a test reads of an event of an `@Analytics` group.
///
/// ```dart
/// await Services.payment.payment.pay(1200);
///
/// expect(Services.analytika.payment.succeeded.sent, [
///   const PaymentSucceededSent(amountCents: 1200, method: PaymentMethod.card),
/// ]);
/// ```
extension AnalytikaTrackTesting<T extends AnalytikaSent> on AnalytikaTrack<T> {
  /// The values the event was sent with since `captureTracksForTest`, oldest
  /// first, without reading the database.
  ///
  /// Throws a [StateError] when nothing captures them: start the test with
  /// `FiberServicesTestBed.start`, `startAnalytikaForTest` or
  /// `captureTracksForTest`.
  @visibleForTesting
  List<T> get sent {
    final capture = TrackCapture.instance;
    if (!capture.isOn) {
      throw StateError(
        'Nothing keeps what ${name.value} was sent with: start the test with FiberServicesTestBed.start, '
        'startAnalytikaForTest or captureTracksForTest.',
      );
    }
    return List<T>.unmodifiable(capture.of(name).whereType<T>());
  }
}
