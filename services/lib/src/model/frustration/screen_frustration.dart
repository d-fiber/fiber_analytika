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
import 'package:fiber_parity/fiber_parity.dart';
import 'package:fiber_services_analytika/src/model/frustration/frustration_score.dart';
import 'package:flutter/foundation.dart';

/// How much the visits of one screen frustrated the user, as
/// `Analytika.screens.frustration` gives it.
@immutable
final class ScreenFrustration with Parity {
  /// The screen.
  final ScreenName screen;

  /// How many visits were read, the visit in progress included.
  final int visits;

  /// The signs of every visit added up.
  final FrustrationScore total;

  /// The frustration of [visits] visits of [screen], whose signs add up to
  /// [total].
  const ScreenFrustration({required this.screen, required this.visits, required this.total});

  /// The frustration of a screen never visited.
  const ScreenFrustration.none(this.screen) : visits = 0, total = FrustrationScore.zero;

  /// The average points of a visit, 0 without visits: the number to
  /// compare between screens.
  double get pointsPerVisit => visits == 0 ? 0 : total.points / visits;

  @override
  void props(ParityProps props) => props
    ..value(name: 'screen', value: screen)
    ..value(name: 'visits', value: visits)
    ..value(name: 'total', value: total);
}
