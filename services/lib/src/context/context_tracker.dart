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
import 'package:fiber_services_analytika/src/context/analytika_context_display.dart';
import 'package:fiber_services_analytika/src/context/reading/analytika_battery_reading.dart';
import 'package:fiber_services_analytika/src/context/reading/analytika_network_reading.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Follows the setup of the device, so that each session and each visit
/// of a screen carries it: the display, the language, the accessibility,
/// the network and the battery.
///
/// The network and the battery are given by the `RunRecorder`, so the
/// device is followed once for both.
@internal
final class ContextTracker with WidgetsBindingObserver {
  AnalytikaContext _context = const AnalytikaContext();

  /// The setup of the device now.
  AnalytikaContext get context => _context;

  /// Starts following the display.
  void start() {
    WidgetsBinding.instance.addObserver(this);
    _context = _withDisplay(_context);
  }

  /// Stops following the display.
  void stop() => WidgetsBinding.instance.removeObserver(this);

  /// Takes [network] as the network of the device.
  void network(AnalytikaNetworkReading network) => _context = _context.withNetwork(network.kind);

  /// Takes [battery] as the battery of the device.
  void battery(AnalytikaBatteryReading battery) => _context = _context.withLowBattery(battery.isLow);

  @override
  void didChangeMetrics() => _context = _withDisplay(_context);

  @override
  void didChangeTextScaleFactor() => _context = _withDisplay(_context);

  @override
  void didChangePlatformBrightness() => _context = _withDisplay(_context);

  @override
  void didChangeLocales(List<Locale>? locales) => _context = _withDisplay(_context);

  @override
  void didChangeAccessibilityFeatures() => _context = _withDisplay(_context);

  static AnalytikaContext _withDisplay(AnalytikaContext context) {
    final dispatcher = WidgetsBinding.instance.platformDispatcher;
    return context.withDisplay(view: firstViewOf(dispatcher), dispatcher: dispatcher, platform: defaultTargetPlatform);
  }
}
