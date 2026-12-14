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

import 'package:fiber_services_analytika/src/analytika.dart';
import 'package:fiber_services_analytika/src/analytika_state.dart';
import 'package:meta/meta.dart';

/// Forgets [Analytika] as the system does when it stops the app: nothing
/// is ended nor written, so that the next `startAnalytikaForTest` finds
/// the rows as they were last written, for a test of a stopped run.
///
/// ```dart
/// await abandonAnalytikaForTest();
/// await startAnalytikaForTest(database: database);
/// expect(Analytika.runs.all.value.last.ending, isNot(AnalytikaRunEnding.closed));
/// ```
@visibleForTesting
Future<void> abandonAnalytikaForTest() => Analytika.abandon();

/// Completes once the version of the app, the app and the device are read
/// from the device source given to `startAnalytikaForTest`, at once when
/// the analytics are not initialized.
@visibleForTesting
Future<void> waitForAnalytikaDescription() => AnalytikaState.recorder?.describing ?? Future<void>.value();
