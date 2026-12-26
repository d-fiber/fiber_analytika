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
import 'package:flutter_test/flutter_test.dart';

final class _Port implements AnalytikaScreenPort {
  final List<String> calls = [];
  ScreenArrival? arrival;
  ScreenExit? exit;
  bool? isNotifying;
  @override
  VisitId? visitId;

  @override
  void opened() => calls.add('opened');

  @override
  void started() => calls.add('started');

  @override
  void sessionStarted({required ScreenArrival arrival, required DateTime now}) {
    calls.add('sessionStarted');
    this.arrival = arrival;
  }

  @override
  void sessionEnded({required ScreenExit exit, required DateTime at}) {
    calls.add('sessionEnded');
    this.exit = exit;
  }

  @override
  void foreground(bool isForeground) => calls.add('foreground $isForeground');

  @override
  void flush(bool isNotifying) {
    calls.add('flush');
    this.isNotifying = isNotifying;
  }

  @override
  void interaction({required InteractionDraft draft, required DateTime at}) =>
      calls.add('interaction ${draft.kind.name}');

  @override
  void stopping() => calls.add('stopping');

  @override
  void closed() => calls.add('closed');
}

final class _Records implements ScreenRecords {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final at = DateTime.utc(2026, 11, 30, 9);
  late _Port port;

  setUp(() => port = _Port());

  tearDown(() {
    AnalytikaLink.detach(port);
    AnalytikaLink.dispose();
  });

  LiveSession session() => LiveSession(id: const SessionId(1), startedAt: at, isLaunch: true, isForeground: true);

  test('a port attached before the opening hears nothing until it opens', () {
    // Act
    AnalytikaLink.attach(port);

    // Assert
    expect(port.calls, isEmpty);
    expect(AnalytikaLink.isInitialized.value, isFalse);
    expect(AnalytikaLink.records, isNull);
    expect(AnalytikaLink.time, isNull);
  });

  test('a port attached late catches up with the opening, the session and the start', () {
    // Arrange
    AnalytikaLink.initialize(records: _Records(), time: MonotonicClock(), isForeground: false);
    AnalytikaLink.start();

    AnalytikaLink.startSession(session: session(), arrival: ScreenArrival.back, now: at);
    // Act
    AnalytikaLink.attach(port);
    AnalytikaLink.attach(port);
    // Assert
    expect(port.calls, ['opened', 'sessionStarted', 'started']);
    expect(port.arrival, ScreenArrival.push);
    expect(AnalytikaLink.isInitialized.value, isTrue);
    expect(AnalytikaLink.isStarted, isTrue);
    expect(AnalytikaLink.isForeground, isFalse);
    expect(AnalytikaLink.session?.id, const SessionId(1));
  });

  test('every step of the analytics reaches the attached port', () {
    // Arrange
    AnalytikaLink.attach(port);
    const draft = InteractionDraft(kind: InteractionKind.tap);

    // Act
    AnalytikaLink.initialize(records: _Records(), time: MonotonicClock(), isForeground: true);
    AnalytikaLink.start();

    AnalytikaLink.startSession(session: session(), arrival: ScreenArrival.back, now: at);
    AnalytikaLink.foreground(false);

    AnalytikaLink.flush(isNotifying: true);
    final isDelivered = AnalytikaLink.interaction(draft: draft, at: at);
    AnalytikaLink.endSession(exit: ScreenExit.background, at: at);
    AnalytikaLink.endSession(exit: ScreenExit.background, at: at);

    AnalytikaLink.stop();
    AnalytikaLink.dispose();
    // Assert
    expect(isDelivered, isTrue);
    expect(port.calls, [
      'opened',
      'started',
      'sessionStarted',
      'foreground false',
      'flush',
      'interaction tap',
      'sessionEnded',
      'stopping',
      'closed',
    ]);
    expect(port.arrival, ScreenArrival.back);
    expect(port.exit, ScreenExit.background);
    expect(port.isNotifying, isTrue);
    expect(AnalytikaLink.isInitialized.value, isFalse);
    expect(AnalytikaLink.isStarted, isFalse);
    expect(AnalytikaLink.isForeground, isTrue);
    expect(AnalytikaLink.session, isNull);
  });

  test('an interaction with no port attached is not delivered', () {
    // Act
    final isDelivered = AnalytikaLink.interaction(
      draft: const InteractionDraft(kind: InteractionKind.tap),
      at: at,
    );

    // Assert
    expect(isDelivered, isFalse);
  });

  test('the visit is the one of the attached port, and a detached port is forgotten', () {
    // Arrange
    port.visitId = const VisitId(4);
    AnalytikaLink.attach(port);
    final visit = AnalytikaLink.visitId;

    // Act
    AnalytikaLink.detach(_Port());
    AnalytikaLink.detach(port);
    // Assert
    expect(visit, const VisitId(4));
    expect(AnalytikaLink.visitId, isNull);
  });
}
