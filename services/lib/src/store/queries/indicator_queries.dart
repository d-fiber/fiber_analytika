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
import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_services_analytika/src/model/analytika_indicators.dart';
import 'package:fiber_services_analytika/src/store/settings/analytika_settings.dart';
import 'package:fiber_services_analytika/src/time/calendar_days.dart';
import 'package:meta/meta.dart';

/// The read of the indicators of use, from the sessions, visits,
/// interactions and events kept, and from the settings that outlive them.
@internal
final class IndicatorQueries {
  /// How many screens [AnalytikaIndicators] ranks.
  static const int topCount = 5;
  final AnalytikaDaos _daos;

  /// The reads of the indicators of [daos].
  const IndicatorQueries(AnalytikaDaos daos) : _daos = daos;

  /// The indicators of use at [now], the exit screens read from every
  /// session but [current], which has not ended.
  AnalytikaIndicators at({required DateTime now, required SessionId? current}) {
    final settings = AnalytikaSettings.read(_daos);
    return AnalytikaIndicators(
      sessionCount: settings.sessionCount,
      activeDays: _activeDays(),
      firstLaunchAt: settings.firstLaunchAt,
      firstVersion: settings.firstVersion,
      currentVersion: _daos.sessions.latestAppVersion(),
      retention: settings.retentionAt(now),
      averageActiveTime: _daos.sessions.averageActiveTime(),
      eventCounts: _eventCounts(),
      tapCounts: _tapCounts(),
      topExitScreens: _daos.insights.lastScreens(current: current, count: topCount),
      topScreens: _daos.visits.topScreens(topCount),
      rageTaps: _countOf(InteractionKind.rageTap),
      deadTaps: _countOf(InteractionKind.deadTap),
    );
  }

  int _activeDays() => {for (final startedAt in _daos.sessions.startTimes()) calendarDayOf(startedAt)}.length;

  Map<AnalytikaEventName, int> _eventCounts() => {
    for (final group in _ranked(groups: _daos.events.countsByName(), nameOf: (name) => name.value))
      group.key: group.value,
  };

  Map<AnalytikaId, int> _tapCounts() => {
    for (final group in _ranked(groups: _daos.interactions.tapCounts(), nameOf: (target) => target ?? ''))
      if (group.key case final target?) AnalytikaId(target): group.value,
  };

  int _countOf(InteractionKind kind) => _daos.interactions.countOf(kind);

  /// [groups] the largest count first, then by the name [nameOf] gives.
  static List<Group<K, int>> _ranked<K>({
    required List<Group<K, int>> groups,
    required String Function(K key) nameOf,
  }) =>
      groups..sort((a, b) => a.value != b.value ? b.value.compareTo(a.value) : nameOf(a.key).compareTo(nameOf(b.key)));
}
