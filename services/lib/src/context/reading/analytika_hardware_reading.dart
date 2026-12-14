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

/// The system and the maker of the device, read once per run for its
/// `RunDevice`.
///
/// ```dart
/// const AnalytikaHardwareReading(
///   osName: 'iOS',
///   osVersion: '17.4',
///   manufacturer: 'Apple',
///   model: 'iPhone15,2',
/// );
/// ```
@immutable
final class AnalytikaHardwareReading {
  /// The name of the system, such as `Android`, `iOS` or `macOS`.
  final String osName;

  /// The version of the system, such as `17.4` or `14`.
  final String osVersion;

  /// The maker of the device, such as `Apple` or `samsung`, `null` when the
  /// system does not tell it.
  final String? manufacturer;

  /// The model of the device, such as `iPhone15,2`, `null` when the system
  /// does not tell it.
  final String? model;

  /// A device running [osName] at [osVersion], made by [manufacturer].
  const AnalytikaHardwareReading({required this.osName, required this.osVersion, this.manufacturer, this.model});
}
