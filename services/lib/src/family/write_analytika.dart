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

import 'package:fiber_services_analytika/src/analytika_state.dart';
import 'package:fiber_services_analytika/src/error/analytika_exception_of.dart';
import 'package:fiber_services_analytika/src/session/analytika_recorder.dart';
import 'package:meta/meta.dart';

/// What [write] changes through the recorder of the analytics, its
/// failures thrown as an `AnalytikaException` that says the analytics could
/// not [action].
///
/// Throws an `AnalytikaException` before `Analytika.initialize()`.
@internal
T writeAnalytika<T>({required T Function(AnalytikaRecorder recorder) write, required String action}) {
  final recorder = AnalytikaState.requireRecorder();
  try {
    return write(recorder);
  } on Object catch (failure, failureStack) {
    throwAsAnalytikaException(error: failure, stackTrace: failureStack, action: action);
  }
}
