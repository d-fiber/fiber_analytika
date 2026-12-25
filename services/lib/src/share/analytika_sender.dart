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

/// Sends the analytics kept on the device to a server the app chooses.
///
/// `analytika` holds no network code: an app that wants its analytics on
/// a server writes this class, gives it to `Analytika.initialize(sender:)`
/// in the service that starts the analytics, and calls
/// `Analytika.share.send()` when it suits it, for example once a day on
/// Wi-Fi.
///
/// ```dart
/// final class HttpAnalytikaSender implements AnalytikaSender {
///   @override
///   Future<void> send(String export) => client.post(uri, body: export);
/// }
/// ```
// A class rather than a function, so that the sender of an app holds its
// client and its settings.
// ignore: one_member_abstracts
abstract interface class AnalytikaSender {
  /// Sends [export], the JSON `Analytika.share.toJson()` writes. It throws
  /// when the server did not receive it, and `Analytika.share.send()`
  /// throws an `AnalytikaException` of code `sendFailed` with that error as
  /// its `cause`.
  Future<void> send(String export);
}
