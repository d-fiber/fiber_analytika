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

import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:fiber_services_analytika_example/src/shop_analytics.dart';
import 'package:material_ui/material_ui.dart';

final class AnalyticsPage extends StatefulWidget {
  final ShopAnalytics analytics;

  const AnalyticsPage({required this.analytics, super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

final class _AnalyticsPageState extends State<AnalyticsPage> {
  AnalytikaSendResult? _lastSend;

  Future<void> _send() async {
    final result = await widget.analytics.send();
    if (mounted) setState(() => _lastSend = result);
  }

  @override
  Widget build(BuildContext context) {
    final analytics = widget.analytics;
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: ListView(
        children: [
          StreamBuilder<int>(
            stream: analytics.paidCarts.stream,
            builder: (context, paid) => ListTile(title: Text('${paid.data ?? 0} carts paid')),
          ),
          if (_lastSend case final result?) ListTile(title: Text('Last send: ${result.name}')),
          OverflowBar(
            alignment: MainAxisAlignment.center,
            children: [
              OutlinedButton(onPressed: () => analytics.cartPaid(items: 2), child: const Text('Pay a cart')),
              FilledButton(onPressed: _send, child: const Text('Send')),
            ],
          ),
        ],
      ),
    );
  }
}
