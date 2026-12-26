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
import 'package:fiber_analytika_example/fiber_analytika_example.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _monday = DateTime.utc(2026, 12, 7, 9);

void main() {
  late AnalytikaDaos daos;
  late CheckoutRecorder recorder;
  late AnalytikaJournal journal;

  setUp(() async {
    daos = AnalytikaDaos();
    await daos.initialize(isInMemory: true);
    recorder = CheckoutRecorder(daos: daos);
    journal = AnalytikaJournal(daos);
  });

  tearDown(() => daos.dispose());

  test('a checkout reads back as its path, its taps and its event', () {
    final session = recorder.record(number: 1, startedAt: _monday, items: 2);

    final summary = journal.latest(1).single;

    expect(summary.id, session);
    expect(summary.path, const [CheckoutRecorder.catalog, CheckoutRecorder.cart]);
    expect(summary.taps, ['add_to_cart', 'add_to_cart', 'pay']);
    expect(summary.events, const [CheckoutRecorder.cartPaid]);
  });

  test('the session ends at the payment, active the whole time', () {
    final session = recorder.record(number: 1, startedAt: _monday, items: 1);

    final row = daos.sessions.key(session).get();

    expect(row?.endedAt, _monday.add(const Duration(seconds: 18)));
    expect(row?.activeTime, const Duration(seconds: 18));
  });

  test('the latest session comes first', () {
    recorder.record(number: 1, startedAt: _monday, items: 1);
    recorder.record(number: 2, startedAt: _monday.add(const Duration(days: 1)), items: 3);

    final latest = journal.latest(2);

    expect(latest.map((summary) => summary.number), [2, 1]);
  });

  test('the counts add up every session kept', () {
    recorder.record(number: 1, startedAt: _monday, items: 1);
    recorder.record(number: 2, startedAt: _monday.add(const Duration(hours: 2)), items: 4);

    final paid = journal.countOf(CheckoutRecorder.cartPaid);
    final catalogTaps = journal.tapsOn(CheckoutRecorder.catalog);

    expect(paid, 2);
    expect(catalogTaps, 5);
  });

  test('the retention deletes the old sessions with their rows', () {
    recorder.record(number: 1, startedAt: _monday, items: 1);
    recorder.record(number: 2, startedAt: _monday.add(const Duration(days: 100)), items: 1);

    final deleted = journal.forgetBefore(_monday.add(const Duration(days: 10)));

    expect(deleted, 1);
    expect(journal.latest(10).map((summary) => summary.number), [2]);
    expect(journal.countOf(CheckoutRecorder.cartPaid), 1);
    expect(journal.tapsOn(CheckoutRecorder.cart), 1);
  });
}
