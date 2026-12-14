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

final class CheckoutRecorder {
  static const ScreenName catalog = ScreenName('/catalog');

  static const ScreenName cart = ScreenName('/cart');

  static const AnalytikaEventName cartPaid = AnalytikaEventName('cart_paid');

  static const AnalytikaTarget addToCart = AnalytikaTarget(label: 'add_to_cart', source: TargetSource.id);

  static const AnalytikaTarget pay = AnalytikaTarget(label: 'pay', source: TargetSource.id);

  final AnalytikaContext context;

  final AnalytikaDaos _daos;

  const CheckoutRecorder({required this._daos, this.context = const AnalytikaContext(locale: 'fr-FR')});

  SessionId record({required int number, required DateTime startedAt, required int items}) => _daos.transaction(() {
    final contextRow = _daos.contexts.rowOf(context);
    final session = _daos.sessions.insert(
      number: number,
      startedAt: startedAt,
      entrySource: EntrySource.launcher,
      buildMode: AnalytikaBuildMode.release,
      context: contextRow,
    );
    var at = startedAt;
    final catalogVisit = _daos.visits.insert(
      sessionId: session,
      screen: catalog,
      position: 0,
      depth: 1,
      arrival: ScreenArrival.push,
      openedAt: at,
      context: contextRow,
      isPingPong: false,
    );
    for (var item = 0; item < items; item++) {
      at = at.add(const Duration(seconds: 5));
      _tap(session: session, visit: catalogVisit, screen: catalog, target: addToCart, at: at);
    }
    at = at.add(const Duration(seconds: 3));
    final cartVisit = _daos.visits.insert(
      sessionId: session,
      screen: cart,
      position: 1,
      depth: 2,
      arrival: ScreenArrival.push,
      openedAt: at,
      context: contextRow,
      isPingPong: false,
    );
    at = at.add(const Duration(seconds: 10));
    _tap(session: session, visit: cartVisit, screen: cart, target: pay, at: at);
    _daos.events.insert(sessionId: session, visitId: cartVisit, at: at, name: cartPaid, fields: {'items': items});
    _daos.sessions.touch(id: session, endedAt: at, activeTime: at.difference(startedAt));
    return session;
  });

  void _tap({
    required SessionId session,
    required VisitId visit,
    required ScreenName screen,
    required AnalytikaTarget target,
    required DateTime at,
  }) {
    _daos.interactions.insert(
      sessionId: session,
      visitId: visit,
      at: at,
      draft: InteractionDraft(kind: InteractionKind.tap, target: target, x: 0.5, y: 0.9),
    );
    _daos.insights.countInHeatmap(screen: screen, kind: InteractionKind.tap, x: 0.5, y: 0.9);
  }
}
