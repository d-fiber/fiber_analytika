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
import 'package:fiber_app_analytika_example/src/cart_screen.dart';
import 'package:fiber_app_analytika_example/src/shop_ids.dart';
import 'package:material_ui/material_ui.dart';

final class CatalogScreen extends StatefulWidget {
  static const String routeName = '/';

  static const List<String> products = ['Apples', 'Bread', 'Cheese'];

  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

final class _CatalogScreenState extends State<CatalogScreen> {
  final List<String> _cart = [];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Shop')),
    body: ListView(
      children: [
        const AnalytikaName(
          name: SectionName('offers'),
          child: SizedBox(height: 120, child: Center(child: Text('Two loaves for the price of one'))),
        ),
        for (final product in CatalogScreen.products)
          ListTile(
            title: Text(product),
            trailing: Tracked(
              id: ShopIds.addToCart,
              child: IconButton(
                tooltip: 'Add $product',
                icon: const Icon(Icons.add_shopping_cart),
                onPressed: () => setState(() => _cart.add(product)),
              ),
            ),
          ),
      ],
    ),
    floatingActionButton: Tracked(
      id: ShopIds.openCart,
      child: FloatingActionButton.extended(
        onPressed: () =>
            Navigator.of(context).pushNamed(CartScreen.routeName, arguments: CartArguments(List.of(_cart))),
        icon: const Icon(Icons.shopping_cart),
        label: Text('Cart (${_cart.length})'),
      ),
    ),
  );
}
