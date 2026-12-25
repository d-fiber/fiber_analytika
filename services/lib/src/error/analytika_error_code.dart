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

/// What went wrong in an `AnalytikaException`, for an app that reacts to
/// each case:
///
/// ```dart
/// switch (failure.code) {
///   case AnalytikaErrorCode.keyUnavailable || AnalytikaErrorCode.unavailable:
///     showStatisticsUnavailable();
///   case _:
///     throw failure;
/// }
/// ```
enum AnalytikaErrorCode {
  /// The analytics were read, cleared or shared before
  /// `Analytika.initialize()` completed, or after `Analytika.dispose()`.
  notInitialized,

  /// `retentionDays` was below 1, or `sessionTimeout` zero or negative.
  invalidOptions,

  /// An event was tracked with an empty or blank name.
  emptyEventName,

  /// An event was tracked with a name longer than 128 characters, or with
  /// fields that take more than 8 KiB of JSON.
  eventTooLarge,

  /// A read was given a query it cannot run: a negative limit, a page size
  /// below 1, or an end before its start.
  invalidQuery,

  /// A file of analytics was asked for where there is no file system, as
  /// in a browser.
  noFileSystem,

  /// The `AnalytikaSender` given to `Analytika.initialize()` threw while it
  /// sent the analytics.
  sendFailed,

  /// The app is built without the encryption of its database: its pubspec
  /// misses the `hooks` block given in the message.
  notEncrypted,

  /// The key store of the system refused the key that protects the
  /// database, so it cannot be opened on this launch.
  keyUnavailable,

  /// The database on the device was written by a newer version of the
  /// app, which this version cannot read, as after a downgrade.
  newerVersion,

  /// The analytics could not be opened, read or written for another
  /// reason: a damaged, locked or read-only database, a full disk, a file
  /// that cannot be written.
  unavailable,
}
