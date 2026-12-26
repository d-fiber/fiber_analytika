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

/// What the app may use of the analytics: the values the screens are
/// named and measured with, and the contracts through which it writes the
/// visits of its screens into the sessions of the services.
///
/// It reads nothing and deletes nothing. The services own the database and
/// the sessions; once they opened, `AnalytikaLink.records` gives the app a
/// `ScreenRecords`, the only writes it can make: the visits and their
/// counters, the interactions, the heatmaps, the features and the replays.
/// An app that wants to read what was recorded asks a service.
///
/// ```dart
/// import 'package:fiber_analytika/recording.dart';
///
/// AnalytikaLink.attach(screens);
/// final records = AnalytikaLink.records;
/// final session = AnalytikaLink.session;
/// if (records != null && session != null) {
///   records.insertInteraction(
///     sessionId: session.id,
///     visitId: visit,
///     at: AnalytikaLink.time!.now(),
///     draft: const InteractionDraft(kind: InteractionKind.tap),
///   );
/// }
/// ```
library;

export 'package:fiber_analytika/src/context/first_view.dart';
export 'package:fiber_analytika/src/dao/visit_counters.dart';
export 'package:fiber_analytika/src/error/analytika_issue.dart';
export 'package:fiber_analytika/src/error/analytika_issues.dart';
export 'package:fiber_analytika/src/error/guard_write.dart';
export 'package:fiber_analytika/src/link/analytika_link.dart';
export 'package:fiber_analytika/src/link/analytika_screen_port.dart';
export 'package:fiber_analytika/src/link/live_session.dart';
export 'package:fiber_analytika/src/link/screen_records.dart';
export 'package:fiber_analytika/src/model/adoption/feature_kind.dart';
export 'package:fiber_analytika/src/model/adoption/feature_name.dart';
export 'package:fiber_analytika/src/model/analytika_build_mode.dart';
export 'package:fiber_analytika/src/model/analytika_context.dart';
export 'package:fiber_analytika/src/model/analytika_event_name.dart';
export 'package:fiber_analytika/src/model/analytika_id.dart';
export 'package:fiber_analytika/src/model/analytika_target.dart';
export 'package:fiber_analytika/src/model/device/analytika_cpu_architecture.dart';
export 'package:fiber_analytika/src/model/device/analytika_network_kind.dart';
export 'package:fiber_analytika/src/model/device/analytika_thermal_state.dart';
export 'package:fiber_analytika/src/model/device_class.dart';
export 'package:fiber_analytika/src/model/entry_source.dart';
export 'package:fiber_analytika/src/model/interaction_kind.dart';
export 'package:fiber_analytika/src/model/overlay_dismissal.dart';
export 'package:fiber_analytika/src/model/overlay_kind.dart';
export 'package:fiber_analytika/src/model/screen_arrival.dart';
export 'package:fiber_analytika/src/model/screen_exit.dart';
export 'package:fiber_analytika/src/model/screen_name.dart';
export 'package:fiber_analytika/src/model/screen_parameter.dart';
export 'package:fiber_analytika/src/model/screen_parameter_name.dart';
export 'package:fiber_analytika/src/model/screen_parameter_source.dart';
export 'package:fiber_analytika/src/model/scrollable_name.dart';
export 'package:fiber_analytika/src/model/section_name.dart';
export 'package:fiber_analytika/src/model/session_id.dart';
export 'package:fiber_analytika/src/model/slow/slow_screen.dart' show SlowScreen;
export 'package:fiber_analytika/src/model/tap_kind.dart';
export 'package:fiber_analytika/src/model/target_source.dart';
export 'package:fiber_analytika/src/options/section_options.dart';
export 'package:fiber_analytika/src/pending/pending_captures.dart';
export 'package:fiber_analytika/src/stored/interaction_detail.dart';
export 'package:fiber_analytika/src/stored/interaction_draft.dart';
export 'package:fiber_analytika/src/stored/replay_kind.dart';
export 'package:fiber_analytika/src/stored/visit_id.dart';
export 'package:fiber_analytika/src/time/active_clock.dart';
export 'package:fiber_analytika/src/time/monotonic_clock.dart';
