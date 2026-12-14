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

/// A custom event of the app, with typed fields, tracked with
/// `Analytika.events.track`.
///
/// Each event is a class: its [name] is a constant declared once on it,
/// and its fields are typed, so an event cannot be tracked with a typo in
/// its name or a field of the wrong type. [toJson] gives the fields as
/// they are kept in the database and in the export.
///
/// ```dart
/// final class CartPaid extends AnalytikaEvent {
///   const CartPaid({required this.items, required this.method});
///
///   static const AnalytikaEventName eventName = AnalytikaEventName(
///     'cart_paid',
///   );
///
///   final int items;
///   final PaymentMethod method;
///
///   @override
///   AnalytikaEventName get name => eventName;
///
///   @override
///   Map<String, Object?> toJson() => {'items': items, 'method': method};
/// }
///
/// Analytika.events.track(const CartPaid(items: 3, method: PaymentMethod.card));
/// ```
///
/// The fields never hold what the user typed, a name, an address, an
/// amount tied to a person or any id: only counts, choices and durations.
abstract base class AnalytikaEvent {
  /// An event, for a subclass.
  const AnalytikaEvent();

  /// The name of this event, the same constant for every event of the
  /// class.
  AnalytikaEventName get name;

  /// The fields of this event as JSON: numbers, strings, booleans, lists
  /// and maps of them. An enum is written by its name, a `DateTime` in ISO
  /// 8601 and a `Duration` in microseconds.
  Map<String, Object?> toJson();
}
