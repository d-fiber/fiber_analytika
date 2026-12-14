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
import 'package:flutter/foundation.dart';

/// Something the user did in a session, read back with
/// `Analytika.interactions.ofSession`: a tap, a focus, a form, a dialog, a tab, a
/// search, or an error and its retry.
///
/// The kinds form a closed family, so a `switch` over them is checked by
/// the analyzer:
///
/// ```dart
/// final label = switch (interaction) {
///   TapInteraction(:final target) => 'Tap on ${target.label}',
///   RageTapInteraction(:final count) => '$count taps in a burst',
///   _ => interaction.runtimeType.toString(),
/// };
/// ```
@immutable
sealed class AnalytikaInteraction {
  /// The id of this interaction in the database.
  final int id;

  /// The session of this interaction.
  final SessionId sessionId;

  /// When it happened, in UTC.
  final DateTime at;

  /// The screen on top when it happened.
  final ScreenName? screen;

  const AnalytikaInteraction({required this.id, required this.sessionId, required this.at, this.screen});

  /// The interaction as JSON, for the export.
  Map<String, Object?> toJson();

  Map<String, Object?> _json({required String kind, required Map<String, Object?> fields}) =>
      withoutNulls({'id': id, 'kind': kind, 'at': at.toIso8601String(), 'screen': screen?.value, ...fields});
}

/// A tap, a double tap, a long press, or a tap on nothing interactive.
final class TapInteraction extends AnalytikaInteraction {
  /// What kind of tap it was.
  final TapKind kind;

  /// The widget it landed on.
  final AnalytikaTarget target;

  /// Where it landed across the app, from 0 on the left to 1 on the right.
  final double x;

  /// Where it landed down the app, from 0 at the top to 1 at the bottom.
  final double y;

  /// A tap as the database keeps it.
  const TapInteraction({
    required super.id,
    required super.sessionId,
    required super.at,
    required this.kind,
    required this.target,
    required this.x,
    required this.y,
    super.screen,
  });

  @override
  Map<String, Object?> toJson() =>
      _json(kind: kind.name, fields: {'target': target.label, 'targetSource': target.source.name, 'x': x, 'y': y});
}

/// A burst of taps at the same place in a short time: the user tapped
/// again and again because nothing seemed to happen.
final class RageTapInteraction extends AnalytikaInteraction {
  /// The widget the burst landed on.
  final AnalytikaTarget target;

  /// Where it landed across the app, from 0 to 1.
  final double x;

  /// Where it landed down the app, from 0 to 1.
  final double y;

  /// How many taps made the burst when it was recorded: the count of
  /// `RageTapOptions.taps`.
  final int count;

  /// A burst as the database keeps it.
  const RageTapInteraction({
    required super.id,
    required super.sessionId,
    required super.at,
    required this.target,
    required this.x,
    required this.y,
    required this.count,
    super.screen,
  });

  @override
  Map<String, Object?> toJson() => _json(
    kind: 'rageTap',
    fields: {'target': target.label, 'targetSource': target.source.name, 'x': x, 'y': y, 'count': count},
  );
}

/// A text field focused, then left. What was typed is never read.
final class FieldFocusInteraction extends AnalytikaInteraction {
  /// The text field.
  final AnalytikaTarget field;

  /// How long it kept the focus.
  final Duration duration;

  /// A focus as the database keeps it.
  const FieldFocusInteraction({
    required super.id,
    required super.sessionId,
    required super.at,
    required this.field,
    required this.duration,
    super.screen,
  });

  @override
  Map<String, Object?> toJson() => _json(
    kind: 'fieldFocus',
    fields: {'field': field.label, 'fieldSource': field.source.name, 'durationMs': duration.inMilliseconds},
  );
}

/// The first field of a `TrackedForm` focused.
final class FormStartedInteraction extends AnalytikaInteraction {
  /// The form.
  final AnalytikaId form;

  /// A start of a form as the database keeps it.
  const FormStartedInteraction({
    required super.id,
    required super.sessionId,
    required super.at,
    required this.form,
    super.screen,
  });

  @override
  Map<String, Object?> toJson() => _json(kind: 'formStarted', fields: {'form': form.name});
}

/// A `TrackedForm` submitted.
final class FormSubmittedInteraction extends AnalytikaInteraction {
  /// The form.
  final AnalytikaId form;

  /// A submission as the database keeps it.
  const FormSubmittedInteraction({
    required super.id,
    required super.sessionId,
    required super.at,
    required this.form,
    super.screen,
  });

  @override
  Map<String, Object?> toJson() => _json(kind: 'formSubmitted', fields: {'form': form.name});
}

/// A `TrackedForm` that started and left the screen without being
/// submitted.
final class FormAbandonedInteraction extends AnalytikaInteraction {
  /// The form.
  final AnalytikaId form;

  /// The last field that had the focus: where the user gave up.
  final AnalytikaTarget? lastField;

  /// An abandoned form as the database keeps it.
  const FormAbandonedInteraction({
    required super.id,
    required super.sessionId,
    required super.at,
    required this.form,
    this.lastField,
    super.screen,
  });

  @override
  Map<String, Object?> toJson() => _json(
    kind: 'formAbandoned',
    fields: {'form': form.name, 'lastField': lastField?.label, 'lastFieldSource': lastField?.source.name},
  );
}

/// A dialog, a bottom sheet or a menu opened above the screen.
final class OverlayOpenedInteraction extends AnalytikaInteraction {
  /// The name of its route, or the type of the route without a name.
  final ScreenName overlay;

  /// What kind of route it is.
  final OverlayKind kind;

  /// An opening as the database keeps it.
  const OverlayOpenedInteraction({
    required super.id,
    required super.sessionId,
    required super.at,
    required this.overlay,
    required this.kind,
    super.screen,
  });

  @override
  Map<String, Object?> toJson() => _json(kind: 'overlayOpened', fields: {'overlay': overlay.value, 'type': kind.name});
}

/// A dialog, a bottom sheet or a menu closed.
final class OverlayClosedInteraction extends AnalytikaInteraction {
  /// The name of its route, or the type of the route without a name.
  final ScreenName overlay;

  /// What kind of route it is.
  final OverlayKind kind;

  /// How it was closed.
  final OverlayDismissal dismissal;

  /// How long it stayed open.
  final Duration openFor;

  /// A closing as the database keeps it.
  const OverlayClosedInteraction({
    required super.id,
    required super.sessionId,
    required super.at,
    required this.overlay,
    required this.kind,
    required this.dismissal,
    required this.openFor,
    super.screen,
  });

  @override
  Map<String, Object?> toJson() => _json(
    kind: 'overlayClosed',
    fields: {
      'overlay': overlay.value,
      'type': kind.name,
      'dismissal': dismissal.name,
      'openMs': openFor.inMilliseconds,
    },
  );
}

/// Another tab selected in a group of tabs.
final class TabChangedInteraction extends AnalytikaInteraction {
  /// The group of tabs.
  final AnalytikaId tabs;

  /// The index of the tab selected, from 0.
  final int index;

  /// A change of tab as the database keeps it.
  const TabChangedInteraction({
    required super.id,
    required super.sessionId,
    required super.at,
    required this.tabs,
    required this.index,
    super.screen,
  });

  @override
  Map<String, Object?> toJson() => _json(kind: 'tabChanged', fields: {'tabs': tabs.name, 'index': index});
}

/// A search launched, as the app reported it: never the query itself.
final class SearchInteraction extends AnalytikaInteraction {
  /// How many characters the query had.
  final int queryLength;

  /// How many results the search gave.
  final int resultCount;

  /// A search as the database keeps it.
  const SearchInteraction({
    required super.id,
    required super.sessionId,
    required super.at,
    required this.queryLength,
    required this.resultCount,
    super.screen,
  });

  @override
  Map<String, Object?> toJson() =>
      _json(kind: 'search', fields: {'queryLength': queryLength, 'resultCount': resultCount});
}

/// An error shown to the user, as the app reported it.
final class ErrorShownInteraction extends AnalytikaInteraction {
  /// The error, named by the app.
  final AnalytikaId error;

  /// An error as the database keeps it.
  const ErrorShownInteraction({
    required super.id,
    required super.sessionId,
    required super.at,
    required this.error,
    super.screen,
  });

  @override
  Map<String, Object?> toJson() => _json(kind: 'errorShown', fields: {'error': error.name});
}

/// A retry after an error, as the app reported it.
final class RetryInteraction extends AnalytikaInteraction {
  /// What was tried again, named by the app.
  final AnalytikaId action;

  /// A retry as the database keeps it.
  const RetryInteraction({
    required super.id,
    required super.sessionId,
    required super.at,
    required this.action,
    super.screen,
  });

  @override
  Map<String, Object?> toJson() => _json(kind: 'retry', fields: {'action': action.name});
}
