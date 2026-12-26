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

import 'package:clock/clock.dart';
import 'package:fiber_services_analytika/src/analytika_state.dart';
import 'package:fiber_services_analytika/src/error/analytika_exception.dart';
import 'package:fiber_services_analytika/src/error/analytika_exception_of.dart';
import 'package:fiber_services_analytika/src/read/read_analytika.dart';
import 'package:fiber_services_analytika/src/read/session_query.dart';
import 'package:fiber_services_analytika/src/share/analytika_send_result.dart';
import 'package:fiber_services_analytika/src/share/export/analytika_export.dart';
import 'package:fiber_services_analytika/src/share/export/write_export.dart'
    if (dart.library.io) 'package:fiber_services_analytika/src/share/export/write_export_native.dart'
    if (dart.library.js_interop) 'package:fiber_services_analytika/src/share/export/write_export_web.dart';
import 'package:meta/meta.dart';

/// The analytics as JSON, reached through `Analytika.share`: [toJson] for
/// a developer, [writeFile] to share as a file, and [send] to the server
/// of the app.
///
/// ```dart
/// final json = Analytika.share.toJson(const SessionQuery(limit: 3));
/// final path = await Analytika.share.writeFile();
/// final result = await Analytika.share.send();
/// ```
final class ShareControl {
  /// The share of `Analytika.share`, which is how an app reaches it.
  @internal
  const ShareControl.internal();

  /// The sessions [query] takes, every session kept when it is left out,
  /// with their visits, interactions and events and the runs they belong
  /// to, as JSON for the developer, with the first launch and the
  /// retention.
  ///
  /// The runs, with the device and its timeline, are only those of the
  /// sessions taken, so that an export of the sessions since the last one
  /// sent repeats no run. The indicators, the usage, the adoption and the
  /// heatmaps are counts over every session kept, with no data of the
  /// device.
  ///
  /// Throws an `AnalytikaException`: of code
  /// `AnalytikaErrorCode.notInitialized` before `Analytika.initialize()`,
  /// `invalidQuery` for a query it cannot run, and `unavailable` when the
  /// analytics cannot be read.
  String toJson([SessionQuery query = const SessionQuery()]) {
    query.check();
    return readAnalytika(
      read: (queries) => AnalytikaExport(
        queries: queries,
        sessions: queries.sessions.where(query),
        indicators: queries.indicators.at(now: clock.now().toUtc(), current: AnalytikaState.recorder?.sessionId),
      ).toJson(),
      action: 'be turned into JSON',
    );
  }

  /// Writes [toJson] of [query] to a file of the temporary folder of the
  /// app and returns its path, to share with a developer.
  ///
  /// The file is not encrypted: it is meant to leave the app.
  ///
  /// Throws what [toJson] throws, and an `AnalytikaException` of code
  /// `noFileSystem` in a browser, where [toJson] gives the JSON to
  /// download, and `unavailable` when the file cannot be written.
  Future<String> writeFile([SessionQuery query = const SessionQuery()]) async {
    final json = toJson(query);
    final stamp = clock.now().toUtc().microsecondsSinceEpoch;
    try {
      return await writeExport(name: 'analytika-$stamp.json', json: json);
    } on Object catch (failure, failureStack) {
      throwAsAnalytikaException(error: failure, stackTrace: failureStack, action: 'be written to a file');
    }
  }

  /// Sends [toJson] of [query] with the `AnalytikaSender` given to
  /// `Analytika.initialize()`.
  ///
  /// Returns [AnalytikaSendResult.sent] once the sender took the JSON. It
  /// sends nothing and returns why before `Analytika.initialize()`, or when
  /// no sender was given.
  ///
  /// Each call sends every session asked for, the ones a previous call
  /// sent included, and has no timeout of its own: the sender owns the
  /// network, its timeouts and its retries.
  ///
  /// Throws what [toJson] throws, and an `AnalytikaException` of code
  /// `sendFailed` when the sender throws, with what it threw as its
  /// `cause`.
  Future<AnalytikaSendResult> send([SessionQuery query = const SessionQuery()]) async {
    query.check();
    final sender = AnalytikaState.sender;
    if (!AnalytikaState.isInitialized.value) return AnalytikaSendResult.notInitialized;
    if (sender == null) return AnalytikaSendResult.noSender;
    final json = toJson(query);
    try {
      await sender(json);
    } on Object catch (failure, failureStack) {
      Error.throwWithStackTrace(
        AnalytikaException.sendFailed(cause: failure, causeStackTrace: failureStack),
        failureStack,
      );
    }
    return AnalytikaSendResult.sent;
  }
}
