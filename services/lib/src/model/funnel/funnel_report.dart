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

import 'package:fiber_parity/fiber_parity.dart';
import 'package:fiber_services_analytika/src/model/funnel/funnel.dart';
import 'package:flutter/foundation.dart';

/// The conversion of a [Funnel] over the recorded sessions.
@immutable
final class FunnelReport with Parity {
  /// The funnel read.
  final Funnel funnel;

  /// How many sessions were read: every session kept by the retention.
  final int sessions;

  /// One report per step of [funnel], in its order.
  final List<FunnelStepReport> steps;

  /// The report of [funnel], one entry of [steps] per step.
  const FunnelReport({required this.funnel, required this.sessions, required this.steps});

  @override
  void props(ParityProps props) => props
    ..value(name: 'funnel', value: funnel)
    ..value(name: 'sessions', value: sessions)
    ..value(name: 'steps', value: steps);
}

/// How many sessions reached one step of a funnel, and how long they took
/// from the step before.
@immutable
final class FunnelStepReport with Parity {
  /// The step.
  final FunnelStep step;

  /// How many sessions reached this step after every step before it.
  final int reached;

  /// How many sessions reached the step before but not this one: 0 for
  /// the first step.
  final int dropOff;

  /// The share of the sessions that reached the first step and reached
  /// this one, from 0 to 1: 1 for the first step when one session reached
  /// it, 0 when none did.
  final double conversion;

  /// The average time from the step before to this one, `null` for the
  /// first step or when no session reached it.
  final Duration? averageTime;

  /// The median time from the step before to this one, `null` for the
  /// first step or when no session reached it.
  final Duration? medianTime;

  /// The report of [step].
  const FunnelStepReport({
    required this.step,
    required this.reached,
    required this.dropOff,
    required this.conversion,
    this.averageTime,
    this.medianTime,
  });

  @override
  void props(ParityProps props) => props
    ..value(name: 'step', value: step)
    ..value(name: 'reached', value: reached)
    ..value(name: 'dropOff', value: dropOff)
    ..value(name: 'conversion', value: conversion)
    ..value(name: 'averageTime', value: averageTime)
    ..value(name: 'medianTime', value: medianTime);
}
