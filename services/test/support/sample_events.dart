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

/// An event a test sends with fields of its choice, through [trackEvent].
abstract base class SampleEvent {
  /// An event, for a subclass.
  const SampleEvent();

  /// The name it is recorded with.
  AnalytikaEventName get name;

  /// Its fields, as they are kept.
  Map<String, Object?> toJson();
}

/// What a [SampleTrack] was sent with.
final class SampleSent extends AnalytikaSent {
  /// The fields sent.
  final Map<String, Object?> fields;

  /// The values of an event sent with [fields].
  const SampleSent(this.fields);

  @override
  void props(ParityProps props) => props.value(name: 'fields', value: fields);
}

/// A track of any name, which sends the fields it is given, as a generated
/// track sends those of its parameters.
final class SampleTrack extends AnalytikaTrack<SampleSent> {
  /// The track of [name].
  const SampleTrack(super.name);

  /// Sends [fields].
  void call(Map<String, Object?> fields) => send(sent: SampleSent(fields), fields: fields);
}

/// Sends [event] through a track of its name.
void trackEvent(SampleEvent event) => SampleTrack(event.name)(event.toJson());

/// How a cart was paid.
enum PaymentMethod {
  /// By card.
  card,

  /// In cash.
  cash,
}

/// A cart paid, for the tests.
final class CartPaid extends SampleEvent {
  /// The name of the event.
  static const AnalytikaEventName eventName = AnalytikaEventName('cart_paid');

  /// How many items the cart held.
  final int items;

  /// How it was paid.
  final PaymentMethod method;

  /// A cart of [items] paid with [method].
  const CartPaid({required this.items, required this.method});

  @override
  AnalytikaEventName get name => eventName;

  @override
  Map<String, Object?> toJson() => {'items': items, 'method': method};
}

/// A product added to the cart, for the tests.
final class ProductAdded extends SampleEvent {
  /// The name of the event.
  static const AnalytikaEventName eventName = AnalytikaEventName('product_added');

  /// A product added.
  const ProductAdded();

  @override
  AnalytikaEventName get name => eventName;

  @override
  Map<String, Object?> toJson() => const {};
}
