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
import 'package:fiber_app_analytika/src/privacy/personal_data.dart';
import 'package:fiber_app_analytika/src/screen/section/screen_scan.dart';
import 'package:fiber_app_analytika/src/widgets/analytika_ignore.dart';
import 'package:fiber_app_analytika/src/widgets/analytika_name.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meta/meta.dart';

/// Measures the screen on top from its elements and their render geometry:
/// the sections that show, the snack bars and the errors of its text
/// fields, and the names of its scrollables.
///
/// A section is a widget inside a scrollable or a column of the screen
/// that carries a `ValueKey<String>`, a `Semantics` label or an
/// `AnalytikaName`. What shows of it is its area inside the screen and
/// inside every scrollable above it. Nothing inside an `AnalytikaIgnore`
/// is measured.
///
/// It keeps what it saw of the screen measured last, so that a snack bar
/// or an error is counted once, until [reset].
@internal
final class ScreenScanner {
  final Set<Element> _snackBars = Set.identity();
  final Map<Element, bool> _fieldErrors = Map.identity();
  final Map<ScrollableState, ScrollableName?> _scrollables = Map.identity();
  int _unnamedScrollables = 0;

  /// Forgets the screen measured last, as when another screen comes on
  /// top.
  void reset() {
    _snackBars.clear();
    _fieldErrors.clear();
    _scrollables.clear();
    _unnamedScrollables = 0;
  }

  /// Measures the screen under [root]: the sections that show at least
  /// [visibleFraction] of their area, the first [maxSections] found from
  /// the top, and the errors that appeared.
  ScreenScan scan({required Element root, required double visibleFraction, required int maxSections}) {
    final screen = _globalRect(root) ?? Rect.zero;
    final walk = _Walk(
      visibleFraction: visibleFraction,
      maxSections: maxSections,
      seenSnackBars: _snackBars,
      fieldErrors: _fieldErrors,
    )..visit(element: root, clip: screen, isInContainer: false);
    _snackBars
      ..clear()
      ..addAll(walk.snackBars);
    _fieldErrors.removeWhere((element, _) => !element.mounted);
    return ScreenScan(visible: walk.visible, snackBars: walk.newSnackBars, fieldErrors: walk.newFieldErrors);
  }

  /// The name of [scrollable] when it shows inside [root] and outside of
  /// any `AnalytikaIgnore`, `null` otherwise.
  ///
  /// It is the name of the nearest `AnalytikaName` or `ValueKey<String>`
  /// above it in the screen, or its axis and its rank among the unnamed
  /// scrollables of the screen, such as `vertical 1`.
  ScrollableName? nameOf({required ScrollableState scrollable, required Element? root}) =>
      _scrollables.putIfAbsent(scrollable, () => _name(scrollable: scrollable, root: root));

  ScrollableName? _name({required ScrollableState scrollable, required Element? root}) {
    final element = scrollable.context as Element;
    if (element.widget is AnalytikaIgnore) return null;
    SectionName? named;
    var isInRoot = root == null;
    var isIgnored = false;
    element.visitAncestorElements((ancestor) {
      if (ancestor.widget is AnalytikaIgnore) {
        isIgnored = true;
        return false;
      }
      if (identical(ancestor, root)) {
        isInRoot = true;
        return false;
      }
      named ??= _nameOfWidget(widget: ancestor.widget, isWithSemantics: false);
      return true;
    });
    if (isIgnored || !isInRoot) return null;
    return ScrollableName(named?.value ?? '${scrollable.position.axis.name} ${++_unnamedScrollables}');
  }

  /// The rectangle of [element] on the screen, in logical pixels, `null`
  /// when it has no laid out box.
  static Rect? _globalRect(Element element) {
    final box = element.renderObject;
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);
  }
}

/// The name [widget] gives a section: an [AnalytikaName], a public
/// `ValueKey<String>`, or a `Semantics` label when [isWithSemantics].
SectionName? _nameOfWidget({required Widget widget, required bool isWithSemantics}) {
  if (widget is AnalytikaName) return widget.name;
  final key = widget.key;
  if (key is ValueKey<String> &&
      key.value.isNotEmpty &&
      widget is! ParentDataWidget &&
      !widget.runtimeType.toString().startsWith('_')) {
    return SectionName(PersonalData.label(key.value));
  }
  if (isWithSemantics && widget is Semantics) {
    final label = widget.properties.label;
    if (label != null && label.isNotEmpty) return SectionName(PersonalData.label(label));
  }
  return null;
}

/// One walk of the elements of a screen.
final class _Walk {
  final double visibleFraction;
  final int maxSections;
  final Set<Element> seenSnackBars;
  final Map<Element, bool> fieldErrors;
  final Set<SectionName> visible = {};
  final List<Element> snackBars = [];
  int newSnackBars = 0;
  int newFieldErrors = 0;
  int _sections = 0;

  _Walk({
    required this.visibleFraction,
    required this.maxSections,
    required this.seenSnackBars,
    required this.fieldErrors,
  });

  void visit({required Element element, required Rect clip, required bool isInContainer}) {
    final widget = element.widget;
    if (widget is AnalytikaIgnore || (widget is Offstage && widget.offstage)) {
      return;
    }
    if (widget is SnackBar) {
      snackBars.add(element);
      if (!seenSnackBars.contains(element)) {
        newSnackBars++;
      }
    } else if (widget is InputDecorator) {
      _checkError(element: element, decoration: widget.decoration);
    }
    if (isInContainer && _sections < maxSections) {
      final name = _nameOfWidget(widget: widget, isWithSemantics: true);
      if (name != null) {
        _sections++;
        if (_shows(element: element, clip: clip)) {
          visible.add(name);
        }
      }
    }
    var childClip = clip;
    var isChildInContainer = isInContainer;
    if (widget is Scrollable) {
      isChildInContainer = true;
      final rect = ScreenScanner._globalRect(element);
      childClip = rect == null ? Rect.zero : clip.intersect(rect);
    } else if (widget is Flex && widget.direction == Axis.vertical) {
      isChildInContainer = true;
    }
    element.visitChildren((child) => visit(element: child, clip: childClip, isInContainer: isChildInContainer));
  }

  bool _shows({required Element element, required Rect clip}) {
    final rect = ScreenScanner._globalRect(element);
    if (rect == null || rect.isEmpty) return false;
    final shown = rect.intersect(clip);
    if (shown.width <= 0 || shown.height <= 0) return false;
    final fraction = (shown.width * shown.height) / (rect.width * rect.height);
    return fraction >= visibleFraction;
  }

  void _checkError({required Element element, required InputDecoration decoration}) {
    final isFailed = decoration.errorText != null || decoration.error != null;
    final isFieldErrorBefore = fieldErrors[element] ?? false;
    fieldErrors[element] = isFailed;
    if (isFailed && !isFieldErrorBefore) {
      newFieldErrors++;
    }
  }
}
