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

import 'package:fiber_analytika/src/model/analytika_target.dart';
import 'package:fiber_analytika/src/model/json_read.dart';
import 'package:fiber_analytika/src/model/overlay_dismissal.dart';
import 'package:fiber_analytika/src/model/overlay_kind.dart';
import 'package:fiber_analytika/src/model/target_source.dart';
import 'package:flutter/foundation.dart';

/// The rare values an interaction keeps beyond its columns: the results of
/// a search, the overlay and its dismissal, the last field of a form.
///
/// The database keeps it as JSON in the column `detail`; [toJson] and
/// [InteractionDetail.fromJson] are the only places that see that JSON.
@immutable
final class InteractionDetail {
  /// The detail of an interaction that keeps none.
  static const InteractionDetail none = InteractionDetail();

  /// How many results a search gave.
  final int? resultCount;

  /// What kind of overlay was opened or closed.
  final OverlayKind? overlay;

  /// How an overlay was closed.
  final OverlayDismissal? dismissal;

  /// The last field a form abandoned had the focus on.
  final AnalytikaTarget? lastField;

  /// A detail with the values its kind uses, the others left `null`.
  const InteractionDetail({this.resultCount, this.overlay, this.dismissal, this.lastField});

  /// The detail kept as [json] in the database, its unknown or missing
  /// values left `null`.
  factory InteractionDetail.fromJson(Map<String, Object?> json) => InteractionDetail(
    resultCount: intOf(json['results']),
    overlay: enumNamed(values: OverlayKind.values, name: json['overlay']),
    dismissal: enumNamed(values: OverlayDismissal.values, name: json['dismissal']),
    lastField: switch (stringOf(json['lastField'])) {
      final String label => AnalytikaTarget(
        label: label,
        source: enumNamed(values: TargetSource.values, name: json['lastFieldSource']) ?? TargetSource.type,
      ),
      null => null,
    },
  );

  /// The detail as the JSON of the column `detail`, without its `null`
  /// values.
  Map<String, Object?> toJson() => withoutNulls({
    'results': resultCount,
    'overlay': overlay?.name,
    'dismissal': dismissal?.name,
    'lastField': lastField?.label,
    'lastFieldSource': lastField?.source.name,
  });
}
