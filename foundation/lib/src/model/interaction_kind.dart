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

import 'package:fiber_analytika/src/model/tap_kind.dart';

/// The kind of an interaction, as the table of the interactions keeps it.
enum InteractionKind {
  /// A tap on an interactive widget.
  tap,

  /// The second tap of a double tap.
  doubleTap,

  /// A long press.
  longPress,

  /// A tap on nothing interactive.
  deadTap,

  /// A burst of taps at the same place.
  rageTap,

  /// A text field focused then left, with the time spent in it.
  fieldFocus,

  /// The first field of a tracked form focused.
  formStarted,

  /// A tracked form submitted.
  formSubmitted,

  /// A tracked form left after it started, without being submitted.
  formAbandoned,

  /// A dialog, a sheet or a menu opened.
  overlayOpened,

  /// A dialog, a sheet or a menu closed.
  overlayClosed,

  /// Another tab selected.
  tabChanged,

  /// A search launched.
  search,

  /// An error shown to the user.
  errorShown,

  /// A retry after an error.
  retry;

  /// The kinds that count as a tap on a widget in the indicators and the
  /// funnels: a dead tap or a rage tap does not.
  static const List<InteractionKind> taps = [tap, doubleTap, longPress];

  /// The kind of tap of one finger this kind records, `null` for a kind
  /// that is not one, a rage tap included.
  TapKind? get tapKind => switch (this) {
    tap => TapKind.tap,
    doubleTap => TapKind.doubleTap,
    longPress => TapKind.longPress,
    deadTap => TapKind.deadTap,
    _ => null,
  };
}
