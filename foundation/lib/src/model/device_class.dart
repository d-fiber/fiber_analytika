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

import 'dart:ui';

import 'package:flutter/foundation.dart';

/// The kind of device the layout of the app sees, from the size of its
/// view and the system.
///
/// It comes from the logical size the app draws in, not from a model
/// name, so it needs no permission and reads the same on every system.
enum DeviceClass {
  /// A view whose shorter side is under [tabletShortestSide] on a mobile
  /// system, or any view that small.
  phone,

  /// A view whose shorter side is at least [tabletShortestSide], on
  /// Android, iOS or Fuchsia.
  tablet,

  /// A view at least [tabletShortestSide] wide and high on macOS, Windows
  /// or Linux.
  desktop;

  /// The shorter side, in logical pixels, from which a view is no longer a
  /// phone: 600, as in the Material layout guidelines.
  static const double tabletShortestSide = 600;

  /// The class of a view of [size], in logical pixels, on [platform].
  static DeviceClass of({required Size size, required TargetPlatform platform}) {
    if (size.shortestSide < tabletShortestSide) return phone;
    return switch (platform) {
      TargetPlatform.macOS || TargetPlatform.windows || TargetPlatform.linux => desktop,
      TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia => tablet,
    };
  }
}
