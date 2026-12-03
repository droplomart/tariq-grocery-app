import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../services/auth.dart';
import '../services/cart.dart';
import '../widgets/common.dart';
import 'checkout_screen.dart';
import 'login_screen.dart';

class CartScreen extends StatefulWidget {
  final bool isTab;
  const CartScreen({super.key, this.isTab = false});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    final msgs = await context.read<Cart>().refresh();
    if (msgs.isNotEmpty && mounted) showMsg(context, msgs.join('\n'));
  }

  Future<void> _checkout() async {
    final auth = context.read<Auth>();
    if (!auth.loggedIn) {
      final ok = await Navigator.push<bool>(
          context, MaterialPageRoute(builder: (_) => const LoginScreen()));
      if (ok != true || !mounted) return;
    }
    if (!mounted) return;
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => const CheckoutScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<Cart>();
    final green = Theme.of(context).colorScheme.primary;
    final belowMin = StoreData.minOrder > 0 && cart.subtotal < StoreData.minOrder;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Cart'),
        automaticallyImplyLeading: !widget.isTab,
        actions: [
          if (!cart.isEmpty)
            TextButton(
              onPressed: () async {
                final yes = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Clear cart?'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(c, false),
                          child: const Text('No')),
                      TextButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('Yes, clear')),
                    ],
                  ),
                );
                if (yes == true) cart.clear();
              },
              child: const Text('Clear'),
            ),
        ],
      ),
      body: cart.isEmpty
          ? EmptyView(
              icon: Icons.shopping_cart_outlined,
              text: 'Your cart is empty',
              buttonText: widget.isTab ? null : 'Start shopping',
              onButton: widget.isTab ? null : () => Navigator.pop(context),
            )
          : RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  ...cart.items.map((i) => Card(
                        elevation: 0,
                        color: Colors.white,
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              NetImage(
                                  url: i.product.image, width: 64, height: 64),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(i.product.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600)),
                                    Text(i.product.unit,
                                        style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 12)),
                                    const SizedBox(height: 4),
                                    Text(money(i.product.finalPrice),
                                        style: TextStyle(
                                            color: green,
                                            fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  SizedBox(
                                      width: 110,
                                      child: QtyButton(product: i.product)),
                                  const SizedBox(height: 6),
                                  Text(money(i.product.finalPrice * i.qty),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      )),
                  Card(
                    elevation: 0,
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          SumRow('Subtotal', money(cart.subtotal)),
                          SumRow(
                              'Delivery fee',
                              cart.deliveryFee == 0
                                  ? 'FREE'
                                  : money(cart.deliveryFee)),
                          const Divider(),
                          SumRow('Total', money(cart.total), bold: true),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : SafeArea(
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (belowMin)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                            'Add ${money(StoreData.minOrder - cart.subtotal)} more (minimum order ${money(StoreData.minOrder)})',
                            style: const TextStyle(
                                color: Colors.orange,
                                fontWeight: FontWeight.w600)),
                      )
                    else if (StoreData.freeAbove > 0 && cart.deliveryFee > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                            'Add ${money(StoreData.freeAbove - cart.subtotal)} more for FREE delivery',
                            style: TextStyle(
                                color: green, fontWeight: FontWeight.w600)),
                      ),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: belowMin ? null : _checkout,
                        child: Text('Checkout  •  ${money(cart.total)}',
                            style: const TextStyle(fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
