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

import 'package:meta/meta.dart';
import 'package:meta/meta_meta.dart';

/// Declares the typed analytics events of a service, which the build of
/// `fiber_services` writes into the part of its file.
///
/// The group is an `abstract final class` of abstract methods, each one an
/// event annotated with [Track]. The service sends them through
/// `analytika.<group>`, and reads how often they were sent through the
/// same getter:
///
/// ```dart
/// part '../../gen/analytika/payments/payment_service.g.dart';
///
/// @Analytics(tag: 'payment')
/// abstract final class PaymentAnalytics {
///   @Track()
///   void succeeded({required int amountCents, required PaymentMethod method});
/// }
///
/// analytika.payment.succeeded(amountCents: 1200, method: PaymentMethod.card);
/// analytika.payment.succeeded.count; // Observable<int>
/// ```
///
/// An event is named after its group and its method, `payment_succeeded`
/// here, and keeps one field per parameter, in snake_case. A parameter is
/// a number, a bool, an enum, an extension type over one of them, or a
/// `@Json` model of them, each nullable or not: never a `String`, so that
/// nothing the user typed and no id leaves the code of the service.
@immutable
@Target({TargetKind.classType})
final class Analytics {
  /// The tag of the group, in snake_case, such as `payment`: the first word
  /// of the name of each of its events.
  final String tag;

  /// The name of the getter of the group on `analytika`, in snake_case and
  /// written in lowerCamelCase, `null` to name it after [tag]:
  /// `tag: 'task_sync'` gives `analytika.taskSync`.
  final String? name;

  /// A group of events of [tag], reached through [name], or [tag] when
  /// there is none.
  const Analytics({required this.tag, this.name});
}

/// Declares an event of an [Analytics] group, named after the tag of the
/// group and the method in snake_case: `succeeded` in the `payment` group
/// is sent as `payment_succeeded`.
///
/// ```dart
/// @Track()
/// void succeeded({required int amountCents});
/// ```
///
/// Renaming the tag or the method renames the event: the events sent
/// before stay under the old name.
@immutable
@Target({TargetKind.method})
final class Track {
  /// An event named after its group and its method.
  const Track();
}
