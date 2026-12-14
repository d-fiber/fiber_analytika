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

import 'package:flutter/foundation.dart';

/// The battery of the device as it changes, for the context of the
/// sessions and visits, the start of a run, its changes, the battery it
/// consumed and its time on a charger.
///
/// ```dart
/// const AnalytikaBatteryReading(
///   level: 18,
///   isPluggedIn: false,
///   isPowerSaving: true,
///   isLow: true,
/// );
/// ```
@immutable
final class AnalytikaBatteryReading {
  /// The charge, from 0 to 100, `null` without a battery or when the
  /// system does not tell it.
  final int? level;

  /// Whether the device is plugged in: charging, full, or held below full
  /// by the system.
  final bool isPluggedIn;

  /// Whether the power saving mode of the system is on.
  final bool isPowerSaving;

  /// Whether the device runs on its battery with 20 % or less left.
  final bool isLow;

  /// A battery at [level], plugged in when [isPluggedIn], in power saving
  /// when [isPowerSaving], low when [isLow].
  const AnalytikaBatteryReading({
    required this.level,
    required this.isPluggedIn,
    required this.isPowerSaving,
    required this.isLow,
  });
}
