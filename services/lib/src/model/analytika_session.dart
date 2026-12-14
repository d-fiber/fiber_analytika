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

/// A recorded session: the app in use, from its start or its return from
/// a long time in the background until it went to the background for long
/// or stopped.
@immutable
final class AnalytikaSession {
  /// The id of this session.
  final SessionId id;

  /// The rank of this session since the first launch, from 1, kept even
  /// after the older sessions are deleted by the retention.
  final int number;

  /// When this session started, in UTC.
  final DateTime startedAt;

  /// When this session was last seen in use, in UTC: the time it went to
  /// the background, its last visit of a screen, or its end. `null` until
  /// one of them is written.
  final DateTime? endedAt;

  /// How long the app was in the foreground during this session, the time
  /// in the background left out.
  final Duration activeTime;

  /// How the user came into the app, as the app told it.
  final EntrySource entrySource;

  /// The time from `Analytika.initialize()` to the first frame, for the
  /// session of a cold start only.
  final Duration? coldStart;

  /// The time between the end of the previous session and the start of
  /// this one, `null` for the first session recorded.
  final Duration? sincePrevious;

  /// The version of the app, such as `1.4.0`, once the system gave it.
  final String? appVersion;

  /// How the app was compiled.
  final AnalytikaBuildMode buildMode;

  /// The setup of the device when this session started.
  final AnalytikaContext? context;

  /// The run, the launch of the app, this session belongs to.
  final AnalytikaRunId? runId;

  /// A session as the database keeps it.
  const AnalytikaSession({
    required this.id,
    required this.number,
    required this.startedAt,
    required this.activeTime,
    required this.entrySource,
    required this.buildMode,
    this.endedAt,
    this.coldStart,
    this.sincePrevious,
    this.appVersion,
    this.context,
    this.runId,
  });

  /// The session as JSON, for the export.
  Map<String, Object?> toJson() => withoutNulls({
    'id': id.value,
    'number': number,
    'startedAt': startedAt.toIso8601String(),
    'endedAt': endedAt?.toIso8601String(),
    'activeMs': activeTime.inMilliseconds,
    'entrySource': entrySource.name,
    'coldStartMs': coldStart?.inMilliseconds,
    'sincePreviousMs': sincePrevious?.inMilliseconds,
    'appVersion': appVersion,
    'buildMode': buildMode.name,
    'context': context?.toJson(),
    'runId': runId?.value,
  });
}
