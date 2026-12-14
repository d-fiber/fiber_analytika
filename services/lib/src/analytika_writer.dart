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
import 'package:fiber_services_analytika/src/family/book/event_book.dart';
import 'package:fiber_services_analytika/src/family/book/interaction_book.dart';
import 'package:fiber_services_analytika/src/model/analytika_event.dart';
import 'package:meta/meta.dart';

/// Records to `Analytika` through a value you can hold and replace.
///
/// Use it in a class that receives its dependencies, such as a service, so
/// that a test can give it a fake writer instead of the real analytics.
///
/// ```dart
/// const AnalytikaWriter analytika = AnalytikaWriter();
///
/// analytika.track(const CartPaid(items: 3, method: PaymentMethod.card));
/// analytika.errorShown(AppIds.paymentRefused);
/// ```
@immutable
final class AnalytikaWriter {
  /// A writer to the analytics of the app.
  const AnalytikaWriter();

  /// Records [event], as `Analytika.events.track` does.
  void track(AnalytikaEvent event) => const EventBook.internal().track(event);

  /// Records that the error [error] was shown, as
  /// `Analytika.interactions.errorShown` does.
  void errorShown(AnalytikaId error) => const InteractionBook.internal().errorShown(error);

  /// Records a retry of [action], as `Analytika.interactions.retried`
  /// does.
  void retried(AnalytikaId action) => const InteractionBook.internal().retried(action);

  /// Records a search, as `Analytika.interactions.searched` does: never
  /// the query.
  void searched({required int queryLength, required int resultCount}) =>
      const InteractionBook.internal().searched(queryLength: queryLength, resultCount: resultCount);
}
