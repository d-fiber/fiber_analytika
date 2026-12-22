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

import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_services_analytika/src/analytika.dart';
import 'package:fiber_services_analytika/src/context/analytika_device_source.dart';
import 'package:fiber_services_analytika/src/options/analytika_options.dart';
import 'package:fiber_services_analytika/src/share/analytika_sender.dart';
import 'package:fiber_services_analytika/src/track/track_capture.dart';
import 'package:meta/meta.dart';
import 'package:sqlite3/common.dart';

/// Starts [Analytika] as `Analytika.initialize()` does, kept as [options]
/// says and sending with [sender], on doubles rather than on the database
/// and the device of the app.
///
/// [database] replaces the encrypted database of the app, which stays the
/// one opened when it is left out, and is not read when another package
/// opened the database first. [device] replaces the real device, and
/// reports nothing unless a test gives its own, so that a widget test
/// completes in its fake time.
///
/// ```dart
/// setUp(() => startAnalytikaForTest(database: sqlite3.openInMemory()));
/// tearDown(Analytika.dispose);
/// ```
///
/// It keeps what the events of the `@Analytics` groups are sent with, for
/// `sent`, as `captureTracksForTest` does. It throws what
/// `Analytika.initialize()` throws.
@visibleForTesting
Future<void> startAnalytikaForTest({
  AnalytikaOptions options = const AnalytikaOptions(),
  AnalytikaSender? sender,
  CommonDatabase? database,
  AnalytikaDeviceSource device = const AnalytikaDeviceSource.none(),
}) {
  TrackCapture.instance.start();
  return Analytika.initializeWith(
    options: options,
    sender: sender,
    database: database,
    device: device,
    keys: const DatabaseKeyStore.secure(),
  );
}
