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

import 'package:fiber_analytika/src/dao/purge_count.dart';

/// The sessions, runs and days of use a purge takes, with what goes with
/// them, as `PurgeDao.sessions` selects them.
///
/// Building it runs nothing; [delete] runs the purge.
///
/// ```dart
/// final purged = daos.purge.sessions(keep: current, before: cutoff).delete();
/// purged.sessions; // how many sessions went
/// ```
final class PurgeSelection {
  final PurgeCount Function() _delete;

  /// The selection whose [delete] runs [_delete].
  const PurgeSelection(this._delete);

  /// Deletes the selected sessions, runs and days in one transaction, and
  /// returns how many sessions and runs went.
  ///
  /// The visits, interactions, events, replays and uses of the features of
  /// a session go with it, and the changes of a run with the run. The
  /// heatmaps are counted anew when a session went, and the setups no row
  /// uses any more are deleted when a session or a run went.
  PurgeCount delete() => _delete();
}
