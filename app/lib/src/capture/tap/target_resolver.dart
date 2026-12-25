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

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:fiber_analytika/recording.dart';
import 'package:fiber_app_analytika/src/capture/tap/tap_target.dart';
import 'package:fiber_app_analytika/src/privacy/personal_data.dart';
import 'package:fiber_app_analytika/src/widgets/analytika_ignore.dart';
import 'package:fiber_app_analytika/src/widgets/analytika_name.dart';
import 'package:fiber_app_analytika/src/widgets/tracked.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meta/meta.dart';

const List<Type> _tapRecognizers = [
  TapGestureRecognizer,
  DoubleTapGestureRecognizer,
  TapAndPanGestureRecognizer,
  TapAndHorizontalDragGestureRecognizer,
  SerialTapGestureRecognizer,
  MultiTapGestureRecognizer,
];

/// How a widget reacts to a press of the user.
enum _PressReaction {
  /// It does not react to a press.
  none,

  /// It only reacts to a press held for the long press timeout.
  longPress,

  /// It reacts to a tap, and so to a long press too.
  tap,
}

/// The elements from [root], the root element of the app, down to the
/// deepest one whose render object [result] hit, found without any code
/// in the widgets themselves. It works in a release build too.
///
/// It is empty when only the render view itself was hit: the app draws
/// nothing there, as before its first frame.
@internal
List<Element> hitPath({required Element root, required HitTestResult result}) {
  final onPath = Set<RenderObject>.identity();
  for (final entry in result.path) {
    final target = entry.target;
    if (target is RenderView) return const [];
    if (target is RenderObject) {
      for (RenderObject? node = target; node != null; node = node.parent) {
        onPath.add(node);
      }
      break;
    }
  }
  if (onPath.isEmpty) return const [];
  return _pathTo(root: root, onPath: onPath);
}

/// What a tap on the deepest element of [path] landed on, [path] going
/// from the top of the app down, as [hitPath] gives it.
@internal
TapTarget describeTap(List<Element> path) => _describe(path);

/// The name of the text field whose focus node is attached to [element].
@internal
AnalytikaTarget describeField(Element element) {
  final path = <Element>[element];
  element.visitAncestorElements((ancestor) {
    path.add(ancestor);
    return true;
  });
  return _describe(path.reversed.toList()).target;
}

/// The elements from [root] down to the deepest one whose render object
/// is in [onPath].
List<Element> _pathTo({required Element root, required Set<RenderObject> onPath}) {
  final path = <Element>[];
  Element? current = root;
  while (current != null) {
    path.add(current);
    Element? next;
    current.visitChildren((child) {
      if (next != null) return;
      final renderObject = child.renderObject;
      if (renderObject != null && onPath.contains(renderObject)) {
        next = child;
      }
    });
    current = next;
  }
  return path;
}

/// The target of [path], from the top of the app down to the deepest
/// element hit.
TapTarget _describe(List<Element> path) {
  final deepest = path.length - 1;
  var interactive = -1;
  var isReactingToTap = false;
  var isBarrier = false;
  for (var i = deepest; i >= 0; i--) {
    final widget = path[i].widget;
    if (widget is ModalBarrier) {
      isBarrier = true;
    }
    final reaction = _reactionOf(widget);
    if (interactive < 0 && reaction != _PressReaction.none) {
      interactive = i;
    }
    if (reaction == _PressReaction.tap) {
      isReactingToTap = true;
    }
  }
  final owner = _ownerAbove(path: path, from: interactive < 0 ? deepest : interactive);
  final scopeTop = owner < 0 ? 0 : _ownerAbove(path: path, from: owner - 1) + 1;
  return TapTarget(
    target:
        _trackedIn(path) ??
        _keyIn(path: path, top: scopeTop) ??
        _semanticsIn(path: path, top: scopeTop) ??
        AnalytikaTarget(
          label: owner < 0 ? path[deepest].widget.runtimeType.toString() : path[owner].widget.runtimeType.toString(),
          source: TargetSource.type,
        ),
    isInteractive: isReactingToTap || isBarrier,
    isReactingToLongPress: interactive >= 0 || isBarrier,
    isBarrier: isBarrier,
  );
}

/// The index of the nearest widget at or above [from] that names what
/// the user sees: a public widget built by the app or by a library, not
/// one of the widgets that only detect a gesture, paint or lay out. A
/// text field inside a form field is named by the form field.
int _ownerAbove({required List<Element> path, required int from}) {
  for (var i = from; i >= 0; i--) {
    if (!_names(path[i].widget)) continue;
    if (path[i].widget is TextField) {
      final formField = _formFieldAbove(path: path, from: i - 1);
      return formField < 0 ? i : formField;
    }
    return i;
  }
  return -1;
}

int _formFieldAbove({required List<Element> path, required int from}) {
  for (var i = from; i >= 0; i--) {
    final widget = path[i].widget;
    if (widget is FormField<Object?>) return i;
    if (_names(widget)) return -1;
  }
  return -1;
}

AnalytikaTarget? _trackedIn(List<Element> path) {
  for (var i = path.length - 1; i >= 0; i--) {
    final widget = path[i].widget;
    if (widget is Tracked) {
      return AnalytikaTarget(label: widget.id.name, source: TargetSource.id);
    }
  }
  return null;
}

AnalytikaTarget? _keyIn({required List<Element> path, required int top}) {
  for (var i = path.length - 1; i >= top; i--) {
    final widget = path[i].widget;
    final key = widget.key;
    if (key is! ValueKey<Object?> ||
        widget is ParentDataWidget ||
        _isPrivate(widget) ||
        key.value.runtimeType.toString().startsWith('_')) {
      continue;
    }
    final label = switch (key.value) {
      final String value => value,
      final Enum value => value.name,
      final num value => '$value',
      _ => null,
    };
    if (label != null && label.isNotEmpty) {
      return AnalytikaTarget(label: PersonalData.label(label), source: TargetSource.key);
    }
  }
  return null;
}

AnalytikaTarget? _semanticsIn({required List<Element> path, required int top}) {
  for (var i = path.length - 1; i >= top; i--) {
    final label = switch (path[i].widget) {
      final Semantics semantics => semantics.properties.label,
      final InputDecorator decorator => decorator.decoration.labelText,
      _ => null,
    };
    if (label != null && label.isNotEmpty) {
      return AnalytikaTarget(label: PersonalData.label(label), source: TargetSource.semantics);
    }
  }
  return null;
}

_PressReaction _reactionOf(Widget widget) {
  if (widget is Slider || widget is RangeSlider || widget is CupertinoSlider) {
    return _PressReaction.tap;
  }
  if (widget is! RawGestureDetector) return _PressReaction.none;
  var reaction = _PressReaction.none;
  for (final type in widget.gestures.keys) {
    if (_tapRecognizers.contains(type)) return _PressReaction.tap;
    if (type == LongPressGestureRecognizer) {
      reaction = _PressReaction.longPress;
    }
  }
  return reaction;
}

/// Whether [widget] names what the user sees, rather than only detecting
/// a gesture, painting, laying out or rebuilding.
bool _names(Widget widget) =>
    (widget is StatelessWidget || widget is StatefulWidget) && !_isPrivate(widget) && !_isPlumbing(widget);

bool _isPlumbing(Widget widget) =>
    widget is GestureDetector ||
    widget is RawGestureDetector ||
    widget is InkResponse ||
    widget is Focus ||
    widget is Actions ||
    widget is Shortcuts ||
    widget is FocusableActionDetector ||
    widget is Builder ||
    widget is StatefulBuilder ||
    widget is Material ||
    widget is Ink ||
    widget is Container ||
    widget is KeyedSubtree ||
    widget is SafeArea ||
    widget is Hero ||
    widget is Tooltip ||
    widget is Visibility ||
    widget is ImplicitlyAnimatedWidget ||
    widget is AnimatedWidget ||
    widget is ValueListenableBuilder<Object?> ||
    widget is StreamBuilderBase<Object?, Object?> ||
    widget is FutureBuilder<Object?> ||
    widget is EditableText ||
    widget is InputDecorator ||
    widget is Theme ||
    widget is CupertinoTheme ||
    widget is TickerMode ||
    widget is Title ||
    widget is CheckedModeBanner ||
    widget is Localizations ||
    widget is Overlay ||
    widget is Navigator ||
    widget is RestorationScope ||
    widget is RootRestorationScope ||
    widget is SharedAppData ||
    widget is DefaultTextEditingShortcuts ||
    widget is ShortcutRegistrar ||
    widget is FocusTraversalGroup ||
    widget is ScaffoldMessenger ||
    widget is PageStorage ||
    widget is ScrollNotificationObserver ||
    widget is Tracked ||
    widget is AnalytikaIgnore ||
    widget is AnalytikaName;

bool _isPrivate(Widget widget) => widget.runtimeType.toString().startsWith('_');
