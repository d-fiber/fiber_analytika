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

import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// Leaves [child] out of what Analytika captures on its own: no tap, no
/// rage tap, no focus of a text field, no scroll and no section is
/// recorded inside it, whatever runs.
///
/// It wins over everything else, a `Tracked` or an `AnalytikaName` inside
/// it included, so that a part of a screen deemed sensitive is never
/// recorded:
///
/// ```dart
/// AnalytikaIgnore(child: PaymentCardForm(controller: card));
/// ```
///
/// It adds nothing to the layout nor to the hit test.
final class AnalytikaIgnore extends StatelessWidget {
  /// The part of the screen left out.
  final Widget child;

  /// Leaves [child] out of the analytics.
  const AnalytikaIgnore({required this.child, super.key});

  @override
  Widget build(BuildContext context) => child;
}

/// Whether one of [path], the elements from the top of the app down, is an
/// [AnalytikaIgnore].
@internal
bool isIgnoredPath(List<Element> path) => path.any((element) => element.widget is AnalytikaIgnore);

/// Whether [element] is inside an [AnalytikaIgnore].
@internal
bool isIgnoredElement(Element element) =>
    element.widget is AnalytikaIgnore || element.findAncestorWidgetOfExactType<AnalytikaIgnore>() != null;
