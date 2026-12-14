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

import 'package:fiber_analytika_example/src/analytika_journal.dart';
import 'package:fiber_analytika_example/src/checkout_recorder.dart';
import 'package:material_ui/material_ui.dart';

final class JournalPage extends StatefulWidget {
  final AnalytikaJournal journal;

  final CheckoutRecorder recorder;

  const JournalPage({required this.journal, required this.recorder, super.key});

  @override
  State<JournalPage> createState() => _JournalPageState();
}

final class _JournalPageState extends State<JournalPage> {
  void _checkout() {
    final latest = widget.journal.latest(1);
    setState(
      () => widget.recorder.record(
        number: latest.isEmpty ? 1 : latest.first.number + 1,
        startedAt: DateTime.now().toUtc(),
        items: 2,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final journal = widget.journal;
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics journal')),
      body: ListView(
        children: [
          ListTile(
            title: Text(
              '${journal.countOf(CheckoutRecorder.cartPaid)} carts paid, '
              '${journal.tapsOn(CheckoutRecorder.cart)} taps on the cart',
            ),
          ),
          for (final session in journal.latest(10))
            ListTile(
              title: Text('Session ${session.number}'),
              subtitle: Text(session.path.join(' > ')),
              trailing: Text('${session.taps.length} taps'),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Record a checkout',
        onPressed: _checkout,
        child: const Icon(Icons.add_shopping_cart),
      ),
    );
  }
}
