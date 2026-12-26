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

import 'sample_events.dart';

/// What the payment of a cart was sent with, as the build writes it.
final class CartPaidSent extends AnalytikaSent {
  /// How many items the cart held.
  final int items;

  /// How it was paid.
  final PaymentMethod method;

  /// A cart of [items] paid with [method].
  const CartPaidSent({required this.items, required this.method});

  @override
  void props(ParityProps props) => props
    ..value(name: 'items', value: items)
    ..value(name: 'method', value: method);
}

/// The payment of a cart, as the build writes the `@Track` of
/// `void paid({required int items, required PaymentMethod method})` kept as
/// `cart_paid`.
final class CartPaidTrack extends AnalytikaTrack<CartPaidSent> {
  /// The track of `cart_paid`.
  const CartPaidTrack() : super(const AnalytikaEventName('cart_paid'));

  /// Sends a cart of [items] paid with [method].
  void call({required int items, required PaymentMethod method}) => send(
    sent: CartPaidSent(items: items, method: method),
    fields: <String, Object?>{'items': items, 'method': method.name},
  );
}

/// What a checkout was sent with.
final class CheckoutStartedSent extends AnalytikaSent {
  /// A checkout started.
  const CheckoutStartedSent();

  @override
  void props(ParityProps props) {}
}

/// A checkout started, as the build writes it.
final class CheckoutStartedTrack extends AnalytikaTrack<CheckoutStartedSent> {
  /// The track of `cart_checkout_started`.
  const CheckoutStartedTrack() : super(const AnalytikaEventName('cart_checkout_started'));

  /// Sends a checkout started.
  void call() => send(sent: const CheckoutStartedSent(), fields: const <String, Object?>{});
}

/// The cart group, as the build writes it for `@Analytics(tag: 'cart')`.
final class CartTracks {
  const CartTracks._();

  /// The payment of a cart.
  CartPaidTrack get paid => const CartPaidTrack();

  /// A checkout started.
  CheckoutStartedTrack get checkoutStarted => const CheckoutStartedTrack();
}

/// The getter of the cart group on `analytika`.
extension CartAnalyticsExtension on AnalytikaGroups {
  /// The events of the cart.
  CartTracks get cart => const CartTracks._();
}

/// The `analytika` of a service.
const AnalytikaWriter analytika = AnalytikaWriter();
