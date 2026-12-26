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
import 'package:fiber_services_analytika/src/model/frustration/frustration_score.dart';
import 'package:fiber_services_analytika/src/model/scroll_depth.dart';
import 'package:fiber_services_analytika/src/model/section_visit.dart';
import 'package:flutter/foundation.dart';

/// One visit of a screen: from the moment it came on top until another
/// screen covered it, it was closed, or the session ended.
///
/// The visit in progress is read live: its counters and its times are up
/// to date whenever it is read.
@immutable
final class ScreenVisit {
  /// The id of this visit in the database.
  final int id;

  /// The session of this visit.
  final SessionId sessionId;

  /// The screen visited.
  final ScreenName screen;

  /// The rank of this visit in its session, from 1: the visits of a
  /// session in this order are its path.
  final int position;

  /// How many screens the navigator of this screen held, this one
  /// included: 1 for the first screen.
  final int depth;

  /// The arguments of the route, only when they implement
  /// `TrackedArguments`.
  final Map<String, Object?>? arguments;

  /// The parameters of the route, as its `ScreenDescriber` gave them, a
  /// value that holds an `@` left out.
  final List<ScreenParameter> parameters;

  /// How the screen came on top.
  final ScreenArrival arrival;

  /// When the visit started, in UTC.
  final DateTime openedAt;

  /// When the visit ended, in UTC, `null` while it lasts or when the app
  /// stopped during it.
  final DateTime? closedAt;

  /// How the visit ended, `null` while it lasts or when the app stopped
  /// during it in the foreground.
  final ScreenExit? exit;

  /// How long the screen was on top with the app in the foreground.
  final Duration activeTime;

  /// How long the screen was visible: on top, the app in the foreground,
  /// and no dialog, sheet or menu over it.
  final Duration visibleTime;

  /// The visible time before the first tap, scroll or focus of the visit,
  /// `null` until there is one.
  final Duration? timeToFirstInteraction;

  /// The time from the push of the screen to its first frame, for a
  /// pushed screen.
  final Duration? firstFrame;

  /// How far the user scrolled the vertical lists of the screen, the
  /// deepest one, from 0 to 100, `null` when nothing scrolled.
  final int? maxScrollPercent;

  /// How far each scrollable of the screen was scrolled.
  final List<ScrollDepth> scrolls;

  /// How many taps, double taps and long presses the visit had.
  final int taps;

  /// How many taps on nothing that reacts the visit had.
  final int deadTaps;

  /// How many bursts of rage taps the visit had.
  final int rageTaps;

  /// How many times a text field got the focus.
  final int fieldsFocused;

  /// How many times the keyboard of the system came up.
  final int keyboardShows;

  /// How many snack bars the screen showed.
  final int snackBars;

  /// How many times an error appeared under one of its text fields.
  final int fieldErrors;

  /// How many sections the visit saw.
  final int sectionsSeen;

  /// How many errors the app reported on the visit with
  /// `Analytika.interactions.errorShown`.
  final int errorsShown;

  /// Whether the visit closed a ping-pong loop of two screens, `A`, `B`,
  /// `A`, `B` in a row, this visit being the last `B`.
  final bool isPingPong;

  /// The time from the arrival to a stable render, as `SlowScreen`
  /// defines it, `null` until the render is stable.
  final Duration? stableRender;

  /// The sections the visit showed, in the order they first showed.
  final List<SectionVisit> sections;

  /// How many frames the engine drew during the visit.
  final int frames;

  /// How many of [frames] took longer than the budget of one frame at the
  /// refresh rate of the display.
  final int jankyFrames;

  /// How many of [jankyFrames] were drawn while the screen was visible.
  final int slowFrames;

  /// The longest frame of the visit, build and raster included.
  final Duration? worstFrame;

  /// The setup of the device when the visit started.
  final AnalytikaContext? context;

  /// A visit as the database keeps it.
  const ScreenVisit({
    required this.id,
    required this.sessionId,
    required this.screen,
    required this.position,
    required this.depth,
    required this.arrival,
    required this.openedAt,
    required this.activeTime,
    required this.frames,
    required this.jankyFrames,
    this.visibleTime = Duration.zero,
    this.taps = 0,
    this.deadTaps = 0,
    this.rageTaps = 0,
    this.fieldsFocused = 0,
    this.keyboardShows = 0,
    this.snackBars = 0,
    this.fieldErrors = 0,
    this.slowFrames = 0,
    this.sectionsSeen = 0,
    this.errorsShown = 0,
    this.isPingPong = false,
    this.parameters = const [],
    this.scrolls = const [],
    this.sections = const [],
    this.arguments,
    this.closedAt,
    this.exit,
    this.firstFrame,
    this.maxScrollPercent,
    this.worstFrame,
    this.timeToFirstInteraction,
    this.stableRender,
    this.context,
  });

  /// Whether the visit was visible less than
  /// `FrustrationScore.quickBackLimit` then closed by a back navigation.
  bool get isQuickBack => exit == ScreenExit.back && visibleTime < FrustrationScore.quickBackLimit;

  /// The signs of frustration of the visit, as `FrustrationScore`
  /// weighs them.
  FrustrationScore get frustration => FrustrationScore(
    rageTaps: rageTaps,
    deadTaps: deadTaps,
    errors: errorsShown + fieldErrors,
    quickBacks: isQuickBack ? 1 : 0,
    pingPongs: isPingPong ? 1 : 0,
  );

  /// The visit as JSON, for the export.
  Map<String, Object?> toJson() => withoutNulls({
    'id': id,
    'screen': screen.value,
    'position': position,
    'depth': depth,
    'arguments': arguments,
    'parameters': parameters.isEmpty ? null : parameters.map((parameter) => parameter.toJson()).toList(),
    'arrival': arrival.name,
    'openedAt': openedAt.toIso8601String(),
    'closedAt': closedAt?.toIso8601String(),
    'exit': exit?.name,
    'activeMs': activeTime.inMilliseconds,
    'visibleMs': visibleTime.inMilliseconds,
    'firstInteractionMs': timeToFirstInteraction?.inMilliseconds,
    'firstFrameMs': firstFrame?.inMilliseconds,
    'maxScrollPercent': maxScrollPercent,
    'scrolls': scrolls.isEmpty ? null : scrolls.map((scroll) => scroll.toJson()).toList(),
    'taps': taps,
    'deadTaps': deadTaps,
    'rageTaps': rageTaps,
    'fieldsFocused': fieldsFocused,
    'keyboardShows': keyboardShows,
    'snackBars': snackBars,
    'fieldErrors': fieldErrors,
    'sectionsSeen': sectionsSeen,
    'errorsShown': errorsShown,
    'pingPong': isPingPong,
    'stableRenderMs': stableRender?.inMilliseconds,
    'sections': sections.isEmpty ? null : sections.map((section) => section.toJson()).toList(),
    'frames': frames,
    'jankyFrames': jankyFrames,
    'slowFrames': slowFrames,
    'worstFrameMs': worstFrame?.inMilliseconds,
    'context': context?.toJson(),
  });
}
