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

import 'package:fiber_analytika/src/model/analytika_target.dart';
import 'package:fiber_analytika/src/model/interaction_kind.dart';
import 'package:fiber_analytika/src/stored/interaction_detail.dart';
import 'package:flutter/foundation.dart';

/// An interaction about to be written, with the columns its kind uses.
@immutable
final class InteractionDraft {
  /// What kind of interaction it is.
  final InteractionKind kind;

  /// The widget, form, group of tabs, overlay or error it is about.
  final AnalytikaTarget? target;

  /// Where a tap landed across the app, from 0 to 1.
  final double? x;

  /// Where a tap landed down the app, from 0 to 1.
  final double? y;

  /// The number of the kind: taps of a burst, milliseconds of a focus or
  /// of an open overlay, index of a tab, length of a query.
  final int? amount;

  /// The rare values of the kind: the overlay and its dismissal, the last
  /// field of a form, the results of a search.
  final InteractionDetail? detail;

  /// An interaction of [kind].
  const InteractionDraft({required this.kind, this.target, this.x, this.y, this.amount, this.detail});
}
