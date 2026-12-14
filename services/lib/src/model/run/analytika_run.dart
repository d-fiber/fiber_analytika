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
import 'package:flutter/foundation.dart';

/// One launch of the app with the analytics on, from its start to
/// its stop: the app, the device, what the device did at the start, and
/// the totals kept up to date while it ran. Its changes are read with
/// `Analytika.runs.timeline(id)`.
///
/// A run is not a session: a session ends after a long time in the
/// background, while a run lasts as long as the process of the app.
@immutable
final class AnalytikaRun {
  /// The id of the run.
  final AnalytikaRunId id;

  /// When the run started, in UTC.
  final DateTime startedAt;

  /// When the run ended, in UTC: the last time it was written when the
  /// system stopped it. `null` while it runs.
  final DateTime? endedAt;

  /// How the run ended.
  final AnalytikaRunEnding ending;

  /// The app that ran.
  final RunApp app;

  /// The device it ran on.
  final RunDevice device;

  /// What the device was doing when the run started.
  final RunStart start;

  /// The totals of the run, up to its end or to now.
  final RunTotals totals;

  /// A run as the database keeps it.
  const AnalytikaRun({
    required this.id,
    required this.startedAt,
    required this.ending,
    required this.app,
    required this.device,
    required this.start,
    required this.totals,
    this.endedAt,
  });

  /// The run as JSON, for the export.
  Map<String, Object?> toJson() => withoutNulls({
    'id': id.value,
    'startedAt': startedAt.toIso8601String(),
    'endedAt': endedAt?.toIso8601String(),
    'ending': ending.name,
    'app': app.toJson(),
    'device': device.toJson(),
    'start': start.toJson(),
    'totals': totals.toJson(),
  });
}
