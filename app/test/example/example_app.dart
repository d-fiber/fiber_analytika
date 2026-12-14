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

import 'package:fiber_app_analytika/fiber_app_analytika.dart';
import 'package:material_ui/material_ui.dart';

import 'details_screen.dart';
import 'home_screen.dart';

/// A small app whose screens, taps, scrolls and sections the capture
/// records: a home screen with a counter and a details screen with
/// sections, followed by one navigator observer.
///
/// The app reads nothing back: what was recorded is read, shown and sent
/// by the services.
final class ExampleApp extends StatelessWidget {
  final AnalytikaNavigatorObserver _observer = AnalytikaNavigatorObserver();

  /// The app on its home screen.
  ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'analytika example',
    navigatorObservers: [_observer],
    routes: {
      HomeScreen.routeName: (context) => const HomeScreen(),
      DetailsScreen.routeName: (context) => const DetailsScreen(),
    },
  );
}
