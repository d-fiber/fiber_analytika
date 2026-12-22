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

/// What a test needs to start Analytika on doubles:
/// `startAnalytikaForTest` gives it a database and a device of its own,
/// and keeps what the events of the `@Analytics` groups were sent with,
/// read back with `sent`,
/// which `Analytika.initialize()` never takes, `abandonAnalytikaForTest`
/// leaves it as a stopped app would, and `waitForAnalytikaDescription`
/// waits for the device to be read. The frames of the screens are the
/// app's: `addFrameTimingsForTest` is in `fiber_app_analytika`.
///
/// ```dart
/// import 'package:fiber_services_analytika/fiber_services_analytika.dart';
/// import 'package:fiber_services_analytika/testing.dart';
/// import 'package:sqlite3/sqlite3.dart';
///
/// void main() {
///   setUp(() async {
///     await startAnalytikaForTest(database: sqlite3.openInMemory());
///   });
///   tearDown(Analytika.dispose);
///
///   test('the cart tracks its payment', () {
///     analytika.cart.paid(items: 3);
///
///     expect(analytika.cart.paid.sent, [const CartPaidSent(items: 3)]);
///     expect(analytika.cart.paid.count.value, 1);
///   });
/// }
/// ```
library;

export 'package:fiber_services_analytika/src/testing/analytika_test_controls.dart';
export 'package:fiber_services_analytika/src/testing/start_analytika_for_test.dart';
export 'package:fiber_services_analytika/src/testing/track_testing.dart';
