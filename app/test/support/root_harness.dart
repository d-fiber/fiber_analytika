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

import 'dart:ui';

import 'package:fiber_app_analytika/fiber_app_analytika.dart';
import 'package:material_ui/material_ui.dart';

import 'recorded.dart';

/// [home] in an app with an `AnalytikaRoot` at its top and an observer on
/// its navigator, built with [routes] and [onGenerateRoute].
Widget rootApp({
  Widget? home,
  Map<String, WidgetBuilder> routes = const {},
  RouteFactory? onGenerateRoute,
  String? initialRoute,
}) => AnalytikaRoot(
  child: MaterialApp(
    home: home,
    routes: routes,
    initialRoute: initialRoute,
    onGenerateRoute: onGenerateRoute,
    navigatorObservers: [AnalytikaNavigatorObserver()],
  ),
);

/// A column of [count] sections of [height] each, keyed `s0`, `s1`...,
/// in a vertical scroll view driven by [controller].
Widget keyedSections({required ScrollController controller, int count = 6, double height = 200}) =>
    SingleChildScrollView(
      controller: controller,
      child: Column(
        children: [
          for (var i = 0; i < count; i++) SizedBox(key: ValueKey('s$i'), width: double.infinity, height: height),
        ],
      ),
    );

/// A frame that took [milliseconds], build and raster together.
FrameTiming frameOf(int milliseconds) => FrameTiming(
  vsyncStart: 0,
  buildStart: 0,
  buildFinish: milliseconds * 500,
  rasterStart: milliseconds * 500,
  rasterFinish: milliseconds * 1000,
  rasterFinishWallTime: milliseconds * 1000,
);

/// The sections the visit in progress saw, by name.
List<String> seenSections() => [
  for (final section in currentVisit().sections)
    if (section.isSeen) section.section.value,
];

/// A route state as a router such as `navigator` puts in
/// `RouteSettings.arguments`.
final class FakeRouteState {
  /// The pattern of the route.
  final String pattern;

  /// The parameters of the path.
  final Map<String, String> path;

  /// The parameters of the query.
  final Map<String, String> query;

  /// The state of [pattern] with [path] and [query] parameters.
  const FakeRouteState({required this.pattern, this.path = const {}, this.query = const {}});
}

/// Describes the screens whose settings hold a [FakeRouteState].
ScreenDescription? describeFake(RouteSettings settings) => switch (settings.arguments) {
  final FakeRouteState state => ScreenDescription(
    name: ScreenName(state.pattern),
    parameters: [
      for (final MapEntry(:key, :value) in state.path.entries)
        ScreenParameter(name: ScreenParameterName(key), value: value, source: ScreenParameterSource.path),
      for (final MapEntry(:key, :value) in state.query.entries)
        ScreenParameter(name: ScreenParameterName(key), value: value, source: ScreenParameterSource.query),
    ],
  ),
  _ => null,
};
