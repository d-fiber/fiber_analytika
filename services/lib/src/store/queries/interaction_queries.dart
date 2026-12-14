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

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:fiber_services_analytika/src/model/analytika_interaction.dart';
import 'package:meta/meta.dart';

/// The reads of the interactions, each read back as the subclass of
/// [AnalytikaInteraction] its kind names.
@internal
final class InteractionQueries {
  final InteractionDao _dao;

  /// The reads of the interactions of [daos].
  InteractionQueries(AnalytikaDaos daos) : _dao = daos.interactions;

  /// The interactions of the session [sessionId], in their order.
  List<AnalytikaInteraction> ofSession(SessionId sessionId) => [
    for (final line in _dao.linesOf(sessionId)) _interactionOf(line),
  ];

  /// The interaction [line] holds, with the screen of its visit.
  ///
  /// The table keeps every kind in the same columns: [line] is read back
  /// as the subclass of [AnalytikaInteraction] its kind names.
  static AnalytikaInteraction _interactionOf(InteractionLine line) {
    final kind = line.kind;
    final id = line.id;
    final sessionId = line.sessionId;
    final at = line.at;
    final screen = line.screen;
    final target = line.fullTarget;
    final label = target.label;
    final x = line.x ?? 0;
    final y = line.y ?? 0;
    final amount = line.amount ?? 0;
    final detail = line.detail ?? InteractionDetail.none;
    TapInteraction tapOf(TapKind tapKind) =>
        TapInteraction(id: id, sessionId: sessionId, at: at, screen: screen, kind: tapKind, target: target, x: x, y: y);
    return switch (kind) {
      InteractionKind.tap => tapOf(TapKind.tap),
      InteractionKind.doubleTap => tapOf(TapKind.doubleTap),
      InteractionKind.longPress => tapOf(TapKind.longPress),
      InteractionKind.deadTap => tapOf(TapKind.deadTap),
      InteractionKind.rageTap => RageTapInteraction(
        id: id,
        sessionId: sessionId,
        at: at,
        screen: screen,
        target: target,
        x: x,
        y: y,
        count: amount,
      ),
      InteractionKind.fieldFocus => FieldFocusInteraction(
        id: id,
        sessionId: sessionId,
        at: at,
        screen: screen,
        field: target,
        duration: Duration(milliseconds: amount),
      ),
      InteractionKind.formStarted => FormStartedInteraction(
        id: id,
        sessionId: sessionId,
        at: at,
        screen: screen,
        form: AnalytikaId(label),
      ),
      InteractionKind.formSubmitted => FormSubmittedInteraction(
        id: id,
        sessionId: sessionId,
        at: at,
        screen: screen,
        form: AnalytikaId(label),
      ),
      InteractionKind.formAbandoned => FormAbandonedInteraction(
        id: id,
        sessionId: sessionId,
        at: at,
        screen: screen,
        form: AnalytikaId(label),
        lastField: detail.lastField,
      ),
      InteractionKind.overlayOpened => OverlayOpenedInteraction(
        id: id,
        sessionId: sessionId,
        at: at,
        screen: screen,
        overlay: ScreenName(label),
        kind: detail.overlay ?? OverlayKind.menu,
      ),
      InteractionKind.overlayClosed => OverlayClosedInteraction(
        id: id,
        sessionId: sessionId,
        at: at,
        screen: screen,
        overlay: ScreenName(label),
        kind: detail.overlay ?? OverlayKind.menu,
        dismissal: detail.dismissal ?? OverlayDismissal.other,
        openFor: Duration(milliseconds: amount),
      ),
      InteractionKind.tabChanged => TabChangedInteraction(
        id: id,
        sessionId: sessionId,
        at: at,
        screen: screen,
        tabs: AnalytikaId(label),
        index: amount,
      ),
      InteractionKind.search => SearchInteraction(
        id: id,
        sessionId: sessionId,
        at: at,
        screen: screen,
        queryLength: amount,
        resultCount: detail.resultCount ?? 0,
      ),
      InteractionKind.errorShown => ErrorShownInteraction(
        id: id,
        sessionId: sessionId,
        at: at,
        screen: screen,
        error: AnalytikaId(label),
      ),
      InteractionKind.retry => RetryInteraction(
        id: id,
        sessionId: sessionId,
        at: at,
        screen: screen,
        action: AnalytikaId(label),
      ),
    };
  }
}
