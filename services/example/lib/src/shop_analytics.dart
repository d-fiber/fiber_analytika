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
import 'package:fiber_services_analytika_example/src/cart_paid.dart';

final class ShopAnalytics {
  static const Funnel checkout = Funnel(
    steps: [
      FunnelStep.screen(ScreenName('/catalog')),
      FunnelStep.screen(ScreenName('/cart')),
      FunnelStep.event(AnalytikaEventName('cart_paid')),
    ],
  );

  static const CartPaidTrack paid = CartPaidTrack();

  final AnalytikaWriter _writer;

  const ShopAnalytics({this._writer = const AnalytikaWriter()});

  void cartPaid({required int items}) => paid(items: items);

  void searched({required String query, required int results}) =>
      _writer.searched(queryLength: query.length, resultCount: results);

  AnalytikaObservable<int> get paidCarts => paid.count;

  FunnelReport checkoutFunnel() => Analytika.reports.funnel(checkout).value;

  Future<AnalytikaSendResult> send({int sessions = 10}) => Analytika.share.send(SessionQuery(limit: sessions));
}
