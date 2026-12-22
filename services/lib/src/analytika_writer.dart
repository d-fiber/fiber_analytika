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
import 'package:fiber_services_analytika/src/family/book/interaction_book.dart';
import 'package:fiber_services_analytika/src/track/analytika_funnel.dart';
import 'package:fiber_services_analytika/src/track/analytika_session_reads.dart';
import 'package:fiber_services_analytika/src/track/analytika_track.dart';
import 'package:meta/meta.dart';

/// What the getters of the `@Analytics` groups extend: each group the
/// build of `fiber_services` writes is a getter on it, such as
/// `analytika.payment`.
///
/// An [AnalytikaWriter] is one, so a service reaches its groups through the
/// `analytika` it already has.
sealed class AnalytikaGroups {}

/// Records to `Analytika` through a value you can hold and replace: the
/// `analytika` of a service.
///
/// A service sends the events of its `@Analytics` group through it, and
/// reads how often they were sent:
///
/// ```dart
/// analytika.payment.succeeded(amountCents: 1200, method: PaymentMethod.card);
/// analytika.payment.succeeded.count;
/// analytika.funnel(steps: [analytika.payment.checkoutStarted, analytika.payment.succeeded]).rate;
/// analytika.session.count;
/// analytika.errorShown(AppIds.paymentRefused);
/// ```
@immutable
final class AnalytikaWriter implements AnalytikaGroups {
  /// A writer to the analytics of the app.
  const AnalytikaWriter();

  /// The conversion of the path through [steps], events of `@Analytics`
  /// groups in the order the user is expected to send them, each next one
  /// within [within] of the first when given.
  ///
  /// ```dart
  /// analytika.funnel(steps: [analytika.payment.checkoutStarted, analytika.payment.succeeded]).rate;
  /// ```
  AnalytikaFunnel funnel({required List<AnalytikaTrack> steps, Duration? within}) =>
      AnalytikaFunnel(steps: steps, within: within);

  /// The session being recorded, and how many sessions started since the
  /// first launch.
  AnalytikaSessionReads get session => const AnalytikaSessionReads.internal();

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
