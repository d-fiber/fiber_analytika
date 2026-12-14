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
import 'package:fiber_services_analytika/src/read/read_equality.dart';
import 'package:flutter/foundation.dart';

/// One step of the structural replay of a session, as
/// `Analytika.sessions.replay` gives them, in the order they happened.
///
/// A replay is made of names, positions relative to the screen and times:
/// never a screenshot, a video, what the user typed, or what a screen
/// showed.
///
/// ```dart
/// for (final event in Analytika.sessions.replay(sessionId).value) {
///   switch (event) {
///     case ReplayScreenEntered(:final screen):
///       print('opened $screen');
///     case ReplayTap(:final x, :final y):
///       print('tapped at $x, $y');
///     case _:
///       break;
///   }
/// }
/// ```
@immutable
sealed class ReplayEvent {
  /// How many events a replay holds at most: the steps written for a
  /// session stop there, and a read gives the earliest ones followed by a
  /// [ReplayTruncated]. Ten thousand events cover a two hour session with
  /// a tap every second.
  static const int limit = LiveSession.replayLimit;

  /// When it happened, in UTC.
  final DateTime at;

  const ReplayEvent(this.at);

  /// The name of its type in the JSON of [toJson].
  String get type;

  /// What it holds beyond its type and its time, as JSON.
  Map<String, Object?> get fields;

  /// The event as JSON, with its type and its time.
  Map<String, Object?> toJson() => {'type': type, 'at': at.toIso8601String(), ...fields};

  @override
  bool operator ==(Object other) =>
      other is ReplayEvent &&
      other.runtimeType == runtimeType &&
      ReadEqualities.jsonEquals(a: other.toJson(), b: toJson());

  @override
  int get hashCode => Object.hash(type, at);
}

/// A screen came on top, which starts its visit.
final class ReplayScreenEntered extends ReplayEvent {
  /// The screen.
  final ScreenName screen;

  /// How it came on top.
  final ScreenArrival arrival;

  /// [screen] came on top at [at], arrived by [arrival].
  const ReplayScreenEntered({required DateTime at, required this.screen, required this.arrival}) : super(at);

  @override
  String get type => 'screenEntered';

  @override
  Map<String, Object?> get fields => {'screen': screen.value, 'arrival': arrival.name};
}

/// The visit of a screen ended.
final class ReplayScreenLeft extends ReplayEvent {
  /// The screen.
  final ScreenName screen;

  /// How the visit ended.
  final ScreenExit exit;

  /// The visit of [screen] ended at [at] as [exit].
  const ReplayScreenLeft({required DateTime at, required this.screen, required this.exit}) : super(at);

  @override
  String get type => 'screenLeft';

  @override
  Map<String, Object?> get fields => {'screen': screen.value, 'exit': exit.name};
}

/// A tap, a double tap, a long press or a dead tap.
final class ReplayTap extends ReplayEvent {
  /// What kind of tap it was.
  final TapKind kind;

  /// Where it landed across the screen, from 0 on the left to 1 on the
  /// right.
  final double x;

  /// Where it landed down the screen, from 0 at the top to 1 at the
  /// bottom.
  final double y;

  /// The widget it landed on, as the analytics named it.
  final AnalytikaTarget target;

  /// A tap of [kind] on [target] at [x], [y].
  const ReplayTap({required DateTime at, required this.kind, required this.x, required this.y, required this.target})
    : super(at);

  @override
  String get type => 'tap';

  @override
  Map<String, Object?> get fields => {
    'kind': kind.name,
    'x': x,
    'y': y,
    'target': target.label,
    'targetSource': target.source.name,
  };
}

/// A burst of rage taps at one place.
final class ReplayRageTap extends ReplayEvent {
  /// How many taps made the burst.
  final int taps;

  /// Where it landed across the screen, from 0 to 1.
  final double x;

  /// Where it landed down the screen, from 0 to 1.
  final double y;

  /// The widget it landed on, as the analytics named it.
  final AnalytikaTarget target;

  /// A burst of [taps] taps on [target] at [x], [y].
  const ReplayRageTap({
    required DateTime at,
    required this.taps,
    required this.x,
    required this.y,
    required this.target,
  }) : super(at);

  @override
  String get type => 'rageTap';

  @override
  Map<String, Object?> get fields => {
    'taps': taps,
    'x': x,
    'y': y,
    'target': target.label,
    'targetSource': target.source.name,
  };
}

/// A scrollable went deeper than ever in its visit, by steps of
/// `ReplayScroll.step` percent.
final class ReplayScroll extends ReplayEvent {
  /// The steps of depth a replay keeps, in percent: a scrollable adds an
  /// event each time it goes past a new multiple of it.
  static const int step = LiveSession.replayScrollStep;

  /// The scrollable.
  final ScrollableName scrollable;

  /// How deep it went, from 0 to 100.
  final int depth;

  /// [scrollable] reached [depth] percent at [at].
  const ReplayScroll({required DateTime at, required this.scrollable, required this.depth}) : super(at);

  @override
  String get type => 'scroll';

  @override
  Map<String, Object?> get fields => {'scrollable': scrollable.value, 'depth': depth};
}

/// A section of the screen counted as seen.
final class ReplaySectionSeen extends ReplayEvent {
  /// The section.
  final SectionName section;

  /// [section] counted as seen at [at].
  const ReplaySectionSeen({required DateTime at, required this.section}) : super(at);

  @override
  String get type => 'sectionSeen';

  @override
  Map<String, Object?> get fields => {'section': section.value};
}

/// A text field kept the focus for a while: its name only, never what was
/// typed in it.
final class ReplayFieldFocus extends ReplayEvent {
  /// The field, as the analytics named it.
  final AnalytikaTarget field;

  /// How long it kept the focus.
  final Duration duration;

  /// [field] got the focus at [at] and kept it for [duration].
  const ReplayFieldFocus({required DateTime at, required this.field, required this.duration}) : super(at);

  @override
  String get type => 'fieldFocus';

  @override
  Map<String, Object?> get fields => {
    'field': field.label,
    'fieldSource': field.source.name,
    'durationMs': duration.inMilliseconds,
  };
}

/// Errors appeared: reported by the app, or under text fields. Their
/// count only, never their text.
final class ReplayErrorsShown extends ReplayEvent {
  /// How many errors appeared.
  final int count;

  /// [count] errors appeared at [at].
  const ReplayErrorsShown({required DateTime at, required this.count}) : super(at);

  @override
  String get type => 'errorsShown';

  @override
  Map<String, Object?> get fields => {'count': count};
}

/// The app went to the background or came back.
final class ReplayLifecycle extends ReplayEvent {
  /// Whether the app came to the foreground.
  final bool isForeground;

  /// The app went to the foreground at [at] when [isForeground], to the
  /// background otherwise.
  const ReplayLifecycle({required DateTime at, required this.isForeground}) : super(at);

  @override
  String get type => 'lifecycle';

  @override
  Map<String, Object?> get fields => {'isForeground': isForeground};
}

/// The replay reached its limit: the events after this one are left out.
final class ReplayTruncated extends ReplayEvent {
  /// How many events are left out.
  final int dropped;

  /// [dropped] events after [at] are left out.
  const ReplayTruncated({required DateTime at, required this.dropped}) : super(at);

  @override
  String get type => 'truncated';

  @override
  Map<String, Object?> get fields => {'dropped': dropped};
}
