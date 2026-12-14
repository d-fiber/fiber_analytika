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
import 'package:fiber_app_analytika/src/app_state.dart';
import 'package:fiber_app_analytika/src/capture/tap/target_resolver.dart';
import 'package:fiber_app_analytika/src/recording/analytika_recording.dart';
import 'package:fiber_app_analytika/src/widgets/analytika_ignore.dart';
import 'package:fiber_app_analytika/src/widgets/tracked_form.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// Follows the focus of the app, and writes the time each text field kept
/// it. What is typed in the field is never read, and a field inside an
/// `AnalytikaIgnore` is not followed.
@internal
final class FocusTracker {
  final ActiveClock _clock = ActiveClock(true);
  FocusNode? _focused;
  AnalytikaTarget? _field;
  Duration _since = Duration.zero;

  /// Starts following the focus.
  void start() => FocusManager.instance.addListener(_onFocusChange);

  /// Stops following the focus, writing the field that has it.
  void stop() {
    FocusManager.instance.removeListener(_onFocusChange);
    _endFocus();
  }

  void _onFocusChange() {
    final node = FocusManager.instance.primaryFocus;
    if (identical(node, _focused)) return;
    _endFocus();
    final context = node?.context;
    if (node == null ||
        context is! Element ||
        context.findAncestorWidgetOfExactType<EditableText>() == null ||
        isIgnoredElement(context)) {
      return;
    }
    final field = describeField(context);
    _focused = node;
    _field = field;
    _since = _clock.elapsed;
    AnalytikaAppState.fieldFocused();
    notifyFormFieldFocused(field: context, target: field);
  }

  void _endFocus() {
    final field = _field;
    _focused = null;
    _field = null;
    if (field != null) {
      AnalytikaRecording.record(
        InteractionDraft(
          kind: InteractionKind.fieldFocus,
          target: field,
          amount: (_clock.elapsed - _since).inMilliseconds,
        ),
      );
    }
  }
}
