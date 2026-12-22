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
import 'package:fiber_services_analytika/src/track/analytika_sent.dart';
import 'package:meta/meta.dart';

/// What the events of the `@Analytics` groups were sent with while a test
/// runs, kept in memory and never written.
///
/// It is off in the app, where an event costs one check of [isOn].
@internal
final class TrackCapture {
  final Map<AnalytikaEventName, List<AnalytikaSent>> _sent = {};
  bool _isOn = false;

  TrackCapture._();

  /// The capture of the app.
  static final TrackCapture instance = TrackCapture._();

  /// Whether what is sent is kept.
  bool get isOn => _isOn;

  /// Keeps what is sent from now on, and forgets what was kept before.
  void start() {
    _sent.clear();
    _isOn = true;
  }

  /// Keeps nothing more, and forgets what was kept.
  void stop() {
    _sent.clear();
    _isOn = false;
  }

  /// Keeps [sent], the values of an event named [name], when the capture is
  /// on.
  void add({required AnalytikaEventName name, required AnalytikaSent sent}) {
    if (!_isOn) return;
    _sent.putIfAbsent(name, () => []).add(sent);
  }

  /// The values the events named [name] were sent with since [start],
  /// oldest first.
  List<AnalytikaSent> of(AnalytikaEventName name) => List.unmodifiable(_sent[name] ?? const <AnalytikaSent>[]);
}
