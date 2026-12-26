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

/// Everything the analytics keep, for the services: the typed
/// tables of the module `analytika` in the shared encrypted database, the
/// values they store, one DAO per family of tables for every read, write
/// and deletion, and the contracts the app and the services meet through.
///
/// `fiber_services_analytika` sets up `AnalytikaDaos` when it starts and
/// never writes SQL itself. The app imports
/// `package:fiber_analytika/recording.dart` instead, which only
/// writes what its screens produce: this library is for the services and
/// for the tests of both sides, which read what was recorded.
///
/// ```dart
/// final daos = AnalytikaDaos();
/// await daos.initialize();
/// final sessions = daos.sessions.latestFirst(limit: 5);
/// await daos.dispose();
/// ```
library;

export 'package:fiber_analytika/gen/database/tables.g.dart';
export 'package:fiber_analytika/recording.dart';
export 'package:fiber_analytika/src/dao/analytika_dao.dart';
export 'package:fiber_analytika/src/dao/analytika_daos.dart';
export 'package:fiber_analytika/src/dao/context_dao.dart';
export 'package:fiber_analytika/src/dao/event_dao.dart';
export 'package:fiber_analytika/src/dao/event_filter.dart';
export 'package:fiber_analytika/src/dao/event_line_selection.dart';
export 'package:fiber_analytika/src/dao/insight_dao.dart';
export 'package:fiber_analytika/src/dao/interaction_dao.dart';
export 'package:fiber_analytika/src/dao/interaction_selection.dart';
export 'package:fiber_analytika/src/dao/limited_query.dart';
export 'package:fiber_analytika/src/dao/purge_count.dart';
export 'package:fiber_analytika/src/dao/purge_dao.dart';
export 'package:fiber_analytika/src/dao/purge_selection.dart';
export 'package:fiber_analytika/src/dao/run_at_key.dart';
export 'package:fiber_analytika/src/dao/run_dao.dart';
export 'package:fiber_analytika/src/dao/session_dao.dart';
export 'package:fiber_analytika/src/dao/setting_at_key.dart';
export 'package:fiber_analytika/src/dao/setting_dao.dart';
export 'package:fiber_analytika/src/dao/setting_selection.dart';
export 'package:fiber_analytika/src/dao/visit_counters.dart';
export 'package:fiber_analytika/src/dao/visit_dao.dart';
export 'package:fiber_analytika/src/dao/visit_selection.dart';
export 'package:fiber_analytika/src/error/analytika_issue.dart';
export 'package:fiber_analytika/src/error/analytika_issues.dart';
export 'package:fiber_analytika/src/feed/analytika_feed.dart';
export 'package:fiber_analytika/src/feed/analytika_table.dart';
export 'package:fiber_analytika/src/feed/feed_listener.dart';
export 'package:fiber_analytika/src/link/dao_screen_records.dart';
export 'package:fiber_analytika/src/model/adoption/feature_kind.dart';
export 'package:fiber_analytika/src/model/adoption/feature_name.dart';
export 'package:fiber_analytika/src/model/analytika_build_mode.dart';
export 'package:fiber_analytika/src/model/analytika_context.dart';
export 'package:fiber_analytika/src/model/analytika_event_name.dart';
export 'package:fiber_analytika/src/model/analytika_target.dart';
export 'package:fiber_analytika/src/model/device/analytika_cpu_architecture.dart';
export 'package:fiber_analytika/src/model/device/analytika_network_kind.dart';
export 'package:fiber_analytika/src/model/device/analytika_thermal_state.dart';
export 'package:fiber_analytika/src/model/device_class.dart';
export 'package:fiber_analytika/src/model/entry_source.dart';
export 'package:fiber_analytika/src/model/interaction_kind.dart';
export 'package:fiber_analytika/src/model/json_read.dart';
export 'package:fiber_analytika/src/model/overlay_dismissal.dart';
export 'package:fiber_analytika/src/model/overlay_kind.dart';
export 'package:fiber_analytika/src/model/run/analytika_run_ending.dart';
export 'package:fiber_analytika/src/model/run/analytika_run_id.dart';
export 'package:fiber_analytika/src/model/run/run_app.dart';
export 'package:fiber_analytika/src/model/run/run_device.dart';
export 'package:fiber_analytika/src/model/run/run_platform.dart';
export 'package:fiber_analytika/src/model/run/run_start.dart';
export 'package:fiber_analytika/src/model/run/run_statistics.dart';
export 'package:fiber_analytika/src/model/run/run_totals.dart';
export 'package:fiber_analytika/src/model/screen_arrival.dart';
export 'package:fiber_analytika/src/model/screen_count.dart';
export 'package:fiber_analytika/src/model/screen_exit.dart';
export 'package:fiber_analytika/src/model/screen_name.dart';
export 'package:fiber_analytika/src/model/screen_parameter.dart';
export 'package:fiber_analytika/src/model/screen_parameter_name.dart';
export 'package:fiber_analytika/src/model/screen_parameter_source.dart';
export 'package:fiber_analytika/src/model/screen_time.dart';
export 'package:fiber_analytika/src/model/scrollable_name.dart';
export 'package:fiber_analytika/src/model/section_name.dart';
export 'package:fiber_analytika/src/model/session_id.dart';
export 'package:fiber_analytika/src/model/slow/slow_screen.dart';
export 'package:fiber_analytika/src/model/tap_kind.dart';
export 'package:fiber_analytika/src/model/target_source.dart';
export 'package:fiber_analytika/src/sql/feature_totals.dart';
export 'package:fiber_analytika/src/sql/frustration_totals.dart';
export 'package:fiber_analytika/src/sql/screen_ending_count.dart';
export 'package:fiber_analytika/src/sql/screen_frames.dart';
export 'package:fiber_analytika/src/sql/screen_kind_count.dart';
export 'package:fiber_analytika/src/sql/screen_totals.dart';
export 'package:fiber_analytika/src/sql/section_totals.dart';
export 'package:fiber_analytika/src/stored/analytika_setting.dart';
export 'package:fiber_analytika/src/stored/context_id.dart';
export 'package:fiber_analytika/src/stored/heatmap_cell.dart';
export 'package:fiber_analytika/src/stored/interaction_detail.dart';
export 'package:fiber_analytika/src/stored/interaction_draft.dart';
export 'package:fiber_analytika/src/stored/json_object.dart';
export 'package:fiber_analytika/src/stored/replay_kind.dart';
export 'package:fiber_analytika/src/stored/screen_parameter_list.dart';
export 'package:fiber_analytika/src/stored/visit_id.dart';
export 'package:fiber_analytika/src/tables/context_row.dart';
export 'package:fiber_analytika/src/tables/day_row.dart';
export 'package:fiber_analytika/src/tables/event_row.dart';
export 'package:fiber_analytika/src/tables/feature_use_row.dart';
export 'package:fiber_analytika/src/tables/heatmap_cell_row.dart';
export 'package:fiber_analytika/src/tables/interaction_row.dart';
export 'package:fiber_analytika/src/tables/replay_row.dart';
export 'package:fiber_analytika/src/tables/run_change_row.dart';
export 'package:fiber_analytika/src/tables/run_row.dart';
export 'package:fiber_analytika/src/tables/scroll_row.dart';
export 'package:fiber_analytika/src/tables/section_row.dart';
export 'package:fiber_analytika/src/tables/session_row.dart';
export 'package:fiber_analytika/src/tables/setting_row.dart';
export 'package:fiber_analytika/src/tables/visit_row.dart';
export 'package:fiber_analytika/src/views/event_line.dart';
export 'package:fiber_analytika/src/views/interaction_line.dart';
export 'package:fiber_analytika/src/views/tap_line.dart';
