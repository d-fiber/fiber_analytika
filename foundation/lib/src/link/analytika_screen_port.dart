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

import 'package:fiber_analytika/src/model/screen_arrival.dart';
import 'package:fiber_analytika/src/model/screen_exit.dart';
import 'package:fiber_analytika/src/stored/interaction_draft.dart';
import 'package:fiber_analytika/src/stored/visit_id.dart';

/// The screens of the app as the sessions of the services see them: what
/// the app attaches to `AnalytikaLink` so that a session opens, closes and
/// counts the visit on top without knowing the app.
///
/// The services call it through `AnalytikaLink` only; the app implements
/// it once, and nothing else does.
///
/// ```dart
/// final class _Screens implements AnalytikaScreenPort {
///   @override
///   void sessionStarted({
///     required ScreenArrival arrival,
///     required DateTime now,
///   }) => openVisitOfScreenOnTop(arrival: arrival, now: now);
///   // ...
/// }
///
/// AnalytikaLink.attach(_Screens());
/// ```
abstract interface class AnalytikaScreenPort {
  /// The visit on top, `null` while none is recorded.
  VisitId? get visitId;

  /// The services opened the database: `AnalytikaLink.records` and
  /// `AnalytikaLink.time` are set.
  void opened();

  /// The services finished starting: what the screens kept before can be
  /// written to the session, when one is recorded.
  void started();

  /// `AnalytikaLink.session` started, arrived by [arrival] at [now]: the
  /// screen on top opens its visit in it.
  void sessionStarted({required ScreenArrival arrival, required DateTime now});

  /// The session ends at [at]: the visit on top closes as [exit].
  void sessionEnded({required ScreenExit exit, required DateTime at});

  /// The app went to the foreground, or left it when [isForeground] is
  /// `false`.
  void foreground(bool isForeground);

  /// Writes what the visit on top counted so far, telling the reads unless
  /// [isNotifying] is `false`.
  void flush({required bool isNotifying});

  /// Writes [draft], made at [at], to the session and the visit on top,
  /// with what it moves in the visit.
  void interaction({required InteractionDraft draft, required DateTime at});

  /// The services stop: nothing new is kept for them, and only the end of
  /// the session may still be written.
  void stopping();

  /// The services closed the database: nothing is written any more.
  void closed();
}
