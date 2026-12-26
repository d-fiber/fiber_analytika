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

/// The time every row of a test starts at, in UTC.
final DateTime day = DateTime.utc(2026, 11, 30, 9);

/// The setup of the device every row of a test points to.
const AnalytikaContext frenchPhone = AnalytikaContext(locale: 'fr-FR');

/// Adds a session started at [at] to [daos], and returns its id.
SessionId addSession({required AnalytikaDaos daos, DateTime? at, AnalytikaRunId? run}) => daos.sessions.insert(
  number: 1,
  startedAt: at ?? day,
  entrySource: EntrySource.unknown,
  buildMode: AnalytikaBuildMode.debug,
  context: daos.contexts.rowOf(frenchPhone),
  runId: run,
);

/// Adds a visit of [screen] to [session] in [daos], and returns its id.
VisitId addVisit({
  required AnalytikaDaos daos,
  required SessionId session,
  ScreenName screen = const ScreenName('/'),
  int position = 0,
  DateTime? at,
}) => daos.visits.insert(
  sessionId: session,
  screen: screen,
  position: position,
  depth: 1,
  arrival: ScreenArrival.push,
  openedAt: at ?? day,
  context: daos.contexts.rowOf(frenchPhone),
  isPingPong: false,
);

/// Adds a run started at [at] to [daos], in the foreground when
/// [isForeground], and returns its id.
AnalytikaRunId addRun({required AnalytikaDaos daos, DateTime? at, bool isForeground = true}) => daos.runs.insert(
  startedAt: at ?? day,
  isForeground: isForeground,
  app: const RunApp(buildMode: AnalytikaBuildMode.debug),
  device: const RunDevice(platform: RunPlatform.android),
  start: RunStart(localTime: at ?? day, utcOffset: Duration.zero),
);
