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

/// Analytics of how the user uses the app, kept encrypted on the device and
/// recorded from `Analytika.initialize()` on: launches, sessions, screens
/// and their sections, taps, custom events, funnels, the performance of each
/// screen and indicators computed from them.
///
/// Use it to learn which screens people use, where they give up and what
/// is slow, without sending anything to a third party. This library is the
/// services side: it starts and stops the analytics, records the runs and
/// the sessions, records the custom events, and reads,
/// sends and deletes what was recorded. The screens, taps and scrolls are
/// recorded by `fiber_app_analytika`: it writes the visits of its screens
/// into the sessions started here, and never reads them back. The device
/// comes from an `AnalytikaDeviceSource`. Removing the call to
/// `Analytika.initialize()` turns the analytics off.
///
/// ```dart
/// await Analytika.initialize();
///
/// analytika.cart.paid(items: 3);
/// final indicators = Analytika.reports.indicators.value;
/// ```
///
/// The events are declared in an `@Analytics` group of the service that
/// sends them, whose code the build of `fiber_services` writes.
library;

export 'package:fiber_analytika/fiber_analytika.dart'
    show
        AnalytikaBuildMode,
        AnalytikaContext,
        AnalytikaCpuArchitecture,
        AnalytikaEventName,
        AnalytikaId,
        AnalytikaIssue,
        AnalytikaIssues,
        AnalytikaNetworkKind,
        AnalytikaRunEnding,
        AnalytikaRunId,
        AnalytikaTarget,
        AnalytikaThermalState,
        DeviceClass,
        EntrySource,
        FeatureKind,
        FeatureName,
        OverlayDismissal,
        OverlayKind,
        RunApp,
        RunDevice,
        RunPlatform,
        RunStart,
        RunStatistics,
        RunTotals,
        ScreenArrival,
        ScreenCount,
        ScreenExit,
        ScreenName,
        ScreenParameter,
        ScreenParameterName,
        ScreenParameterSource,
        ScreenTime,
        ScrollableName,
        SectionName,
        SectionOptions,
        SessionId,
        SlowScreen,
        TapKind,
        TargetSource,
        WriteFailure;
export 'package:fiber_parity/fiber_parity.dart' show ParityProps;
export 'package:fiber_services_analytika/src/analytika.dart' show Analytika;
export 'package:fiber_services_analytika/src/analytika_writer.dart';
export 'package:fiber_services_analytika/src/annotation/analytics.dart';
export 'package:fiber_services_analytika/src/context/analytika_context_display.dart';
export 'package:fiber_services_analytika/src/context/analytika_device_source.dart';
export 'package:fiber_services_analytika/src/context/reading/analytika_app_reading.dart';
export 'package:fiber_services_analytika/src/context/reading/analytika_battery_reading.dart';
export 'package:fiber_services_analytika/src/context/reading/analytika_cpu_reading.dart';
export 'package:fiber_services_analytika/src/context/reading/analytika_hardware_reading.dart';
export 'package:fiber_services_analytika/src/context/reading/analytika_memory_reading.dart';
export 'package:fiber_services_analytika/src/context/reading/analytika_network_reading.dart';
export 'package:fiber_services_analytika/src/context/reading/analytika_region_reading.dart';
export 'package:fiber_services_analytika/src/context/reading/analytika_storage_reading.dart';
export 'package:fiber_services_analytika/src/error/analytika_error_code.dart';
export 'package:fiber_services_analytika/src/error/analytika_exception.dart';
export 'package:fiber_services_analytika/src/error/capped_retention.dart';
export 'package:fiber_services_analytika/src/error/dropped_event.dart';
export 'package:fiber_services_analytika/src/family/book/breadcrumb_book.dart';
export 'package:fiber_services_analytika/src/family/book/current_run_observable.dart';
export 'package:fiber_services_analytika/src/family/book/current_visit_observable.dart';
export 'package:fiber_services_analytika/src/family/book/event_book.dart';
export 'package:fiber_services_analytika/src/family/book/interaction_book.dart';
export 'package:fiber_services_analytika/src/family/book/report_book.dart';
export 'package:fiber_services_analytika/src/family/book/run_book.dart';
export 'package:fiber_services_analytika/src/family/book/screen_book.dart';
export 'package:fiber_services_analytika/src/family/book/session_book.dart';
export 'package:fiber_services_analytika/src/family/control/share_control.dart';
export 'package:fiber_services_analytika/src/model/adoption/feature_adoption.dart';
export 'package:fiber_services_analytika/src/model/analytika_indicators.dart';
export 'package:fiber_services_analytika/src/model/analytika_interaction.dart';
export 'package:fiber_services_analytika/src/model/analytika_session.dart';
export 'package:fiber_services_analytika/src/model/breadcrumb/analytika_breadcrumbs.dart';
export 'package:fiber_services_analytika/src/model/breadcrumb/screen_breadcrumb.dart';
export 'package:fiber_services_analytika/src/model/breadcrumb/tap_breadcrumb.dart';
export 'package:fiber_services_analytika/src/model/exit/exit_screen.dart';
export 'package:fiber_services_analytika/src/model/exit/session_ending.dart';
export 'package:fiber_services_analytika/src/model/frustration/frustration_score.dart';
export 'package:fiber_services_analytika/src/model/frustration/screen_frustration.dart';
export 'package:fiber_services_analytika/src/model/funnel/funnel.dart';
export 'package:fiber_services_analytika/src/model/funnel/funnel_report.dart';
export 'package:fiber_services_analytika/src/model/heatmap/heatmap_grid.dart';
export 'package:fiber_services_analytika/src/model/heatmap/tap_heatmap.dart';
export 'package:fiber_services_analytika/src/model/journey/journey.dart';
export 'package:fiber_services_analytika/src/model/journey/journey_query.dart';
export 'package:fiber_services_analytika/src/model/journey/screen_transition.dart';
export 'package:fiber_services_analytika/src/model/recorded_event.dart';
export 'package:fiber_services_analytika/src/model/replay/replay_event.dart';
export 'package:fiber_services_analytika/src/model/run/analytika_run.dart';
export 'package:fiber_services_analytika/src/model/run/run_change.dart';
export 'package:fiber_services_analytika/src/model/screen_performance.dart';
export 'package:fiber_services_analytika/src/model/screen_stats.dart';
export 'package:fiber_services_analytika/src/model/screen_visit.dart';
export 'package:fiber_services_analytika/src/model/scroll_depth.dart';
export 'package:fiber_services_analytika/src/model/section_stats.dart';
export 'package:fiber_services_analytika/src/model/section_visit.dart';
export 'package:fiber_services_analytika/src/model/usage/retention_day.dart';
export 'package:fiber_services_analytika/src/model/usage/retention_report.dart';
export 'package:fiber_services_analytika/src/model/usage/retention_status.dart';
export 'package:fiber_services_analytika/src/options/analytika_options.dart';
export 'package:fiber_services_analytika/src/read/analytika_observable.dart';
export 'package:fiber_services_analytika/src/read/event/event_cursor.dart';
export 'package:fiber_services_analytika/src/read/event/event_order.dart';
export 'package:fiber_services_analytika/src/read/event/event_page.dart';
export 'package:fiber_services_analytika/src/read/event/event_page_request.dart';
export 'package:fiber_services_analytika/src/read/event/event_query.dart';
export 'package:fiber_services_analytika/src/read/event/event_selection.dart';
export 'package:fiber_services_analytika/src/read/session_query.dart';
export 'package:fiber_services_analytika/src/read/session_selection.dart';
export 'package:fiber_services_analytika/src/share/analytika_send_result.dart';
export 'package:fiber_services_analytika/src/share/analytika_sender.dart';
export 'package:fiber_services_analytika/src/track/analytika_funnel.dart';
export 'package:fiber_services_analytika/src/track/analytika_sent.dart';
export 'package:fiber_services_analytika/src/track/analytika_session_reads.dart';
export 'package:fiber_services_analytika/src/track/analytika_track.dart';
