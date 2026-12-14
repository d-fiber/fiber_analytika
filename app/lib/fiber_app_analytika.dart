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

/// The app side of the analytics: what follows the screens, their
/// sections, the taps and the scrolls, and records the visits they
/// produce.
///
/// `AnalytikaRoot` wraps the app and starts `AnalytikaApp`, the
/// `AnalytikaNavigatorObserver` follows the screens, and `Tracked`,
/// `TrackedForm`, `TrackedTabs`, `AnalytikaName` and `AnalytikaIgnore` name
/// or hide what the user touches. The visits are written into the sessions
/// the services record, through `package:fiber_analytika`: the
/// app only writes what its screens produce, and never reads, changes or
/// deletes what was recorded, which is the job of
/// `fiber_services_analytika`. Nothing is written while the services never
/// called `Analytika.initialize()`.
///
/// ```dart
/// Future<void> main() async {
///   await Analytika.initialize();
///   runApp(
///     AnalytikaRoot(
///       child: MaterialApp(navigatorObservers: [AnalytikaNavigatorObserver()]),
///     ),
///   );
/// }
///
/// Tracked(id: const AnalytikaId('pay'), child: payButton);
/// ```
library;

export 'package:fiber_analytika/recording.dart'
    show AnalytikaId, ScreenName, ScreenParameter, ScreenParameterName, ScreenParameterSource, SectionName;
export 'package:fiber_app_analytika/src/analytika_app.dart';
export 'package:fiber_app_analytika/src/model/screen_description.dart';
export 'package:fiber_app_analytika/src/model/tracked_arguments.dart';
export 'package:fiber_app_analytika/src/screen/navigation/analytika_navigator_observer.dart';
export 'package:fiber_app_analytika/src/screen/navigation/screen_describer.dart';
export 'package:fiber_app_analytika/src/widgets/analytika_ignore.dart' show AnalytikaIgnore;
export 'package:fiber_app_analytika/src/widgets/analytika_name.dart';
export 'package:fiber_app_analytika/src/widgets/analytika_root.dart';
export 'package:fiber_app_analytika/src/widgets/tracked.dart';
export 'package:fiber_app_analytika/src/widgets/tracked_form.dart' show TrackedForm;
export 'package:fiber_app_analytika/src/widgets/tracked_tabs.dart';
