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

import 'package:fiber_analytika/src/columns/json_object_column.dart';
import 'package:fiber_analytika/src/columns/milliseconds_column.dart';
import 'package:fiber_analytika/src/columns/screen_parameters_column.dart';
import 'package:fiber_analytika/src/model/screen_arrival.dart';
import 'package:fiber_analytika/src/model/screen_exit.dart';
import 'package:fiber_analytika/src/model/screen_name.dart';
import 'package:fiber_analytika/src/model/session_id.dart';
import 'package:fiber_analytika/src/stored/json_object.dart';
import 'package:fiber_analytika/src/stored/screen_parameter_list.dart';
import 'package:fiber_analytika/src/stored/visit_id.dart';
import 'package:fiber_analytika/src/tables/context_row.dart';
import 'package:fiber_analytika/src/tables/session_row.dart';
import 'package:fiber_database/fiber_database.dart';

/// One visit of a screen: a row of `analytika_screen_visits`, with the
/// counters the visit on top keeps up to date, read back with the setup of
/// the device it was recorded in.
///
/// The index of the session, the position and the screen covers the path
/// of each session, which the journeys read without touching the rows.
@Table(
  name: 'screen_visits',
  indexes: [
    Index(['sessionId', 'position', 'screen']),
  ],
)
final class VisitRow {
  /// The key the database gave it.
  @PrimaryKey.rowId()
  final VisitId id;

  /// The session it belongs to, which deletes it with itself.
  @References(table: SessionRow, onDelete: OnChange.cascade)
  final SessionId sessionId;

  /// The screen.
  @Indexed()
  final ScreenName screen;

  /// Its index in the path of its session, from 0.
  final int position;

  /// How many routes were under it.
  final int depth;

  /// The arguments of the route, as JSON, when the app tracks them.
  @Convert(JsonObjectColumn())
  final JsonObject? arguments;

  /// How it was reached.
  final ScreenArrival arrival;

  /// When it opened.
  final DateTime openedAt;

  /// When it closed, `null` while it is open.
  final DateTime? closedAt;

  /// How it closed, `null` while it is open.
  final ScreenExit? exit;

  /// How long the app was in the foreground on it.
  @Convert(MillisecondsColumn())
  @Default.stored(0)
  @ColumnName('active_ms')
  final Duration activeTime;

  /// The time from its opening to its first frame.
  @Convert(MillisecondsColumn())
  @ColumnName('first_frame_ms')
  final Duration? firstFrame;

  /// The deepest it was scrolled, in percent.
  final int? maxScroll;

  /// The frames drawn while it was on top.
  final int frames;

  /// The frames drawn later than their budget.
  final int jankyFrames;

  /// The longest frame, kept in microseconds.
  @ColumnName('worst_frame_us')
  final Duration? worstFrame;

  /// The setup of the device it was recorded in.
  final ContextRow? context;

  /// How long it was visible.
  @Convert(MillisecondsColumn())
  @Default.stored(0)
  @ColumnName('visible_ms')
  final Duration visibleTime;

  /// The taps on it.
  final int taps;

  /// The taps that hit nothing.
  final int deadTaps;

  /// The bursts of angry taps.
  final int rageTaps;

  /// The text fields focused.
  final int fieldsFocused;

  /// The times the keyboard showed.
  final int keyboardShows;

  /// The snack bars shown.
  final int snackBars;

  /// The errors shown under text fields.
  final int fieldErrors;

  /// The frames slower than the slow budget.
  final int slowFrames;

  /// The sections seen.
  final int sectionsSeen;

  /// The time from its opening to its first interaction.
  @Convert(MillisecondsColumn())
  @ColumnName('first_interaction_ms')
  final Duration? firstInteraction;

  /// The parameters of the screen, as JSON, `null` when it has none.
  @Convert(ScreenParametersColumn())
  final ScreenParameterList? parameters;

  /// The errors shown on it.
  final int errorsShown;

  /// Whether it went back and forth with the screen before it.
  @ColumnName('ping_pong')
  final bool isPingPong;

  /// The time from its opening to the end of its first burst of frames.
  @Convert(MillisecondsColumn())
  @ColumnName('stable_render_ms')
  final Duration? stableRender;

  /// The row of a visit.
  const VisitRow({
    required this.id,
    required this.sessionId,
    required this.screen,
    required this.position,
    required this.depth,
    required this.arrival,
    required this.openedAt,
    this.arguments,
    this.closedAt,
    this.exit,
    this.activeTime = Duration.zero,
    this.firstFrame,
    this.maxScroll,
    this.frames = 0,
    this.jankyFrames = 0,
    this.worstFrame,
    this.context,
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
    this.firstInteraction,
    this.parameters,
    this.errorsShown = 0,
    this.isPingPong = false,
    this.stableRender,
  });
}
