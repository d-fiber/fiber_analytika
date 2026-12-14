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

import 'package:fiber_analytika/recording.dart';
import 'package:fiber_app_analytika/src/recording/analytika_recording.dart';
import 'package:material_ui/material_ui.dart';

/// Records each change of tab of a [TabController] as the group of tabs
/// [id], whether the user tapped a tab or swiped.
///
/// It follows [controller], or the `DefaultTabController` above it when
/// none is given.
///
/// ```dart
/// DefaultTabController(
///   length: 3,
///   child: TrackedTabs(
///     id: AppIds.catalogTabs,
///     child: Scaffold(appBar: AppBar(bottom: const TabBar(tabs: tabs))),
///   ),
/// );
/// ```
///
/// A `NavigationBar` or a `BottomNavigationBar` has no controller: its
/// `onDestinationSelected` calls a service, which records the change with
/// `Analytika.interactions.tabChanged`.
final class TrackedTabs extends StatefulWidget {
  /// The name of the group of tabs in the analytics.
  final AnalytikaId id;

  /// The controller to follow, the `DefaultTabController` above when
  /// `null`.
  final TabController? controller;

  /// The tabs and their views.
  final Widget child;

  /// Records the changes of tab of [controller] as [id].
  const TrackedTabs({required this.id, required this.child, this.controller, super.key});

  @override
  State<TrackedTabs> createState() => _TrackedTabsState();
}

final class _TrackedTabsState extends State<TrackedTabs> {
  TabController? _controller;
  int? _index;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attach(widget.controller ?? DefaultTabController.maybeOf(context));
  }

  @override
  void didUpdateWidget(TrackedTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    _attach(widget.controller ?? DefaultTabController.maybeOf(context));
  }

  void _attach(TabController? controller) {
    if (identical(controller, _controller)) return;
    _controller?.removeListener(_onChange);
    _controller = controller;
    _index = controller?.index;
    controller?.addListener(_onChange);
  }

  void _onChange() {
    final controller = _controller;
    if (controller == null || controller.index == _index) return;
    _index = controller.index;
    AnalytikaRecording.record(
      InteractionDraft(
        kind: InteractionKind.tabChanged,
        target: AnalytikaTarget(label: widget.id.name, source: TargetSource.id),
        amount: controller.index,
      ),
    );
  }

  @override
  void dispose() {
    _controller?.removeListener(_onChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
