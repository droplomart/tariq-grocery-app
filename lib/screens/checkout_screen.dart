import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../services/api.dart';
import '../services/cart.dart';
import '../widgets/common.dart';
import 'address_form_screen.dart';
import 'order_detail_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  List<Address> addresses = [];
  int? selected;
  bool loading = true;
  bool placing = false;
  String? error;
  final note = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final d = await Api.get('address.php', {'action': 'list'});
      final list =
          toList(d).map((e) => Address.fromJson(toMap(e))).toList();
      if (!mounted) return;
      setState(() {
        addresses = list;
        if (selected == null || !list.any((a) => a.id == selected && a.inArea)) {
          final ok = list.where((a) => a.inArea);
          selected = ok.isEmpty ? null : ok.first.id;
        }
        loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          error = e.message;
          loading = false;
        });
      }
    }
  }

  Future<void> _openAddress([Address? a]) async {
    final r = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => AddressFormScreen(address: a)));
    if (r == true) _load();
  }

  Future<void> _place() async {
    final cart = context.read<Cart>();
    if (selected == null) return showMsg(context, 'Please select an address');
    if (cart.isEmpty) return showMsg(context, 'Your cart is empty');

    setState(() => placing = true);
    try {
      final d = toMap(await Api.post('orders.php', 'place', {
        'address_id': selected,
        'payment_method': 'cod',
        'note': note.text.trim(),
        'items': cart.items
            .map((i) => {'id': i.product.id, 'qty': i.qty})
            .toList(),
      }));
      await cart.clear();
      ordersRefresh.value++;
      if (!mounted) return;
      final nav = Navigator.of(context);
      nav.popUntil((r) => r.isFirst);
      nav.push(MaterialPageRoute(
          builder: (_) =>
              OrderDetailScreen(id: toI(d['order_id']), justPlaced: true)));
    } on ApiException catch (e) {
      if (!mounted) return;
      showMsg(context, e.message);
      cart.refresh();
    } finally {
      if (mounted) setState(() => placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<Cart>();
    final green = Theme.of(context).colorScheme.primary;

    Widget body;
    if (loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (error != null) {
      body = ErrorView(message: error!, onRetry: _load);
    } else {
      body = ListView(
        padding: const EdgeInsets.all(14),
        children: [
          const Text('Delivery address',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...addresses.map((a) {
            final sel = a.id == selected;
            return Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                    color: sel ? green : Colors.grey.shade200, width: sel ? 2 : 1),
              ),
              child: ListTile(
                onTap: a.inArea ? () => setState(() => selected = a.id) : null,
                leading: Icon(
                  sel ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: a.inArea ? green : Colors.grey,
                ),
                title: Text(a.label,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(a.inArea
                    ? a.full
                    : '${a.full}\nOutside delivery area'),
                trailing: IconButton(
                    onPressed: () => _openAddress(a),
                    icon: const Icon(Icons.edit_outlined)),
              ),
            );
          }),
          OutlinedButton.icon(
            onPressed: () => _openAddress(),
            icon: const Icon(Icons.add_location_alt_outlined),
            label: const Text('Add new address'),
          ),
          const SizedBox(height: 20),
          const Text('Payment',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: green, width: 2),
            ),
            child: ListTile(
              leading: Icon(Icons.radio_button_checked, color: green),
              title: const Text('Cash on Delivery'),
              trailing: const Icon(Icons.payments_outlined),
            ),
          ),
          const Card(
            elevation: 0,
            color: Colors.white,
            child: ListTile(
              enabled: false,
              leading: Icon(Icons.radio_button_off),
              title: Text('Card payment'),
              subtitle: Text('Coming soon'),
              trailing: Icon(Icons.credit_card),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: note,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Note for delivery (optional)',
              hintText: 'e.g. Call me when you arrive',
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 0,
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  SumRow('Items (${cart.count})', money(cart.subtotal)),
                  SumRow('Delivery fee',
                      cart.deliveryFee == 0 ? 'FREE' : money(cart.deliveryFee)),
                  const Divider(),
                  SumRow('Total', money(cart.total), bold: true),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: body,
      bottomNavigationBar: SafeArea(
        child: Container(
          color: Colors.white,
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: (placing || selected == null || loading) ? null : _place,
              child: placing
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5))
                  : Text(
                      selected == null
                          ? 'Add a delivery address'
                          : 'Place order  •  ${money(cart.total)}',
                      style: const TextStyle(fontSize: 16)),
            ),
          ),
        ),
      ),
    );
  }
}
