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

import 'package:fiber_app_analytika/fiber_app_analytika.dart';
import 'package:fiber_app_analytika_example/src/cart_arguments.dart';
import 'package:fiber_app_analytika_example/src/shop_ids.dart';
import 'package:material_ui/material_ui.dart';

final class CartScreen extends StatefulWidget {
  static const String routeName = '/cart';

  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

final class _CartScreenState extends State<CartScreen> {
  bool _isPaid = false;

  void _pay(BuildContext context) {
    TrackedForm.submitted(context);
    setState(() => _isPaid = true);
  }

  @override
  Widget build(BuildContext context) {
    final arguments = ModalRoute.settingsOf(context)?.arguments;
    final products = arguments is CartArguments ? arguments.products : const <String>[];
    return Scaffold(
      appBar: AppBar(title: Text('Cart (${products.length})')),
      body: _isPaid
          ? const Center(child: Text('Paid, thank you'))
          : TrackedForm(
              id: ShopIds.checkout,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final product in products) Text(product),
                  const Tracked(
                    id: ShopIds.email,
                    child: TextField(decoration: InputDecoration(labelText: 'Email')),
                  ),
                  const AnalytikaIgnore(
                    child: TextField(decoration: InputDecoration(labelText: 'Card number')),
                  ),
                  const SizedBox(height: 16),
                  Builder(
                    builder: (context) => Tracked(
                      id: ShopIds.pay,
                      child: FilledButton(
                        onPressed: products.isEmpty ? null : () => _pay(context),
                        child: const Text('Pay'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
