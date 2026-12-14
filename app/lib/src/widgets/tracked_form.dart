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
import 'package:fiber_app_analytika/src/recording/analytika_recording.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// A form whose start, submission and abandonment the analytics record,
/// with the field where the user gave up.
///
/// The form starts when one of its text fields gets the focus, as
/// `AnalytikaApp` sees it. The app tells when it
/// is submitted with [TrackedForm.submitted]. A form that started and leaves
/// the tree without being submitted, most often because the user went back, is
/// recorded as abandoned, with the last field that had the focus.
///
/// ```dart
/// TrackedForm(
///   id: AppIds.signUp,
///   child: Column(children: [
///     Tracked(id: AppIds.email, child: TextField(controller: email)),
///     Builder(
///       builder: (context) => FilledButton(
///         onPressed: () {
///           TrackedForm.submitted(context);
///           signUp();
///         },
///         child: const Text('Sign up'),
///       ),
///     ),
///   ]),
/// );
/// ```
final class TrackedForm extends StatefulWidget {
  /// The name of the form in the analytics.
  final AnalytikaId id;

  /// The fields of the form, and anything around them.
  final Widget child;

  /// The form [id] around [child].
  const TrackedForm({required this.id, required this.child, super.key});

  /// Records the submission of the nearest [TrackedForm] above [context],
  /// which starts again at its next focus. Does nothing without one.
  static void submitted(BuildContext context) => context.findAncestorStateOfType<_TrackedFormState>()?._submit();

  @override
  State<TrackedForm> createState() => _TrackedFormState();
}

final class _TrackedFormState extends State<TrackedForm> {
  bool _isStarted = false;
  AnalytikaTarget? _lastField;

  AnalytikaTarget get _form => AnalytikaTarget(label: widget.id.name, source: TargetSource.id);

  void _fieldFocused(AnalytikaTarget field) {
    _lastField = field;
    if (_isStarted) return;
    _isStarted = true;
    AnalytikaRecording.record(InteractionDraft(kind: InteractionKind.formStarted, target: _form));
  }

  void _submit() {
    _isStarted = false;
    _lastField = null;
    AnalytikaRecording.record(InteractionDraft(kind: InteractionKind.formSubmitted, target: _form));
  }

  @override
  void dispose() {
    if (_isStarted) {
      final lastField = _lastField;
      AnalytikaRecording.record(
        InteractionDraft(
          kind: InteractionKind.formAbandoned,
          target: _form,
          detail: lastField == null ? null : InteractionDetail(lastField: lastField),
        ),
      );
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Tells the nearest [TrackedForm] above [field] that the text field named
/// [target] got the focus, which starts the form.
@internal
void notifyFormFieldFocused({required BuildContext field, required AnalytikaTarget target}) =>
    field.findAncestorStateOfType<_TrackedFormState>()?._fieldFocused(target);
