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

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:flutter/widgets.dart';

/// The display of the device read into an [AnalytikaContext].
///
/// The context itself is a stored value of the data layer, which knows
/// nothing of the views of Flutter; reading them is the work of the
/// capture, so it lives here, beside the tracker of the context.
///
/// ```dart
/// final context = const AnalytikaContext().withDisplay(
///   view: PlatformDispatcher.instance.implicitView,
///   dispatcher: PlatformDispatcher.instance,
///   platform: defaultTargetPlatform,
/// );
/// ```
extension AnalytikaContextDisplayExtension on AnalytikaContext {
  /// This context with the display, the language and the accessibility of
  /// [view] and [dispatcher], on [platform].
  ///
  /// The network and the battery are kept as they were: they come from the
  /// device, not from the view. Without a [view], as before the first frame,
  /// the class of the device and the orientation are left out.
  AnalytikaContext withDisplay({
    required FlutterView? view,
    required PlatformDispatcher dispatcher,
    required TargetPlatform platform,
  }) {
    final size = view == null ? null : view.physicalSize / view.devicePixelRatio;
    final features = dispatcher.accessibilityFeatures;
    return AnalytikaContext(
      deviceClass: size == null ? null : DeviceClass.of(size: size, platform: platform),
      orientation: size == null
          ? null
          : size.height >= size.width
          ? Orientation.portrait
          : Orientation.landscape,
      isDarkMode: dispatcher.platformBrightness == Brightness.dark,
      textScale: (dispatcher.textScaleFactor * 100).roundToDouble() / 100,
      locale: dispatcher.locale.toLanguageTag(),
      isScreenReaderOn: features.accessibleNavigation,
      isBoldText: features.boldText,
      isHighContrast: features.highContrast,
      isReduceMotion: features.disableAnimations,
      network: network,
      isLowBattery: isLowBattery,
    );
  }
}
