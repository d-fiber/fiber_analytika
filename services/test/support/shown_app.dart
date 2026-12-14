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

import 'dart:async';

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_services_analytika/src/analytika_state.dart';
import 'package:material_ui/material_ui.dart';

import 'seed_screens.dart';

/// The home screen of [shownApp], as an observer names the first route.
const ScreenName homeScreen = ScreenName('/');

/// [home] in a plain app whose screen is shown to the analytics through
/// `AnalytikaRecording`, as the observer of the capture shows it, so that
/// a test of the services records visits without the app package.
Widget shownApp(Widget home) => _ShownApp(home: home);

/// Shows [screen] on top, the screen before it ending as [exit].
void showScreen({
  required ScreenName screen,
  ScreenExit exit = ScreenExit.covered,
  ScreenArrival arrival = ScreenArrival.push,
}) => seedScreen(screen: screen, exit: exit, arrival: arrival);

/// Records a tap on the button [label] of the screen on top.
void recordTap(String label) => AnalytikaState.record(
  InteractionDraft(
    kind: InteractionKind.tap,
    target: AnalytikaTarget(label: label, source: TargetSource.type),
    x: 0.5,
    y: 0.5,
  ),
);

final class _ShownApp extends StatefulWidget {
  final Widget home;

  const _ShownApp({required this.home});

  @override
  State<_ShownApp> createState() => _ShownAppState();
}

final class _ShownAppState extends State<_ShownApp> {
  @override
  void initState() {
    super.initState();
    scheduleMicrotask(() => showScreen(screen: homeScreen));
  }

  @override
  Widget build(BuildContext context) => MaterialApp(home: widget.home);
}
