import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models.dart';
import '../services/api.dart';
import '../widgets/common.dart';

class OrderDetailScreen extends StatefulWidget {
  final int id;
  final bool justPlaced;
  const OrderDetailScreen({super.key, required this.id, this.justPlaced = false});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  Map<String, dynamic>? o;
  String? error;
  Timer? timer;
  bool cancelling = false;

  @override
  void initState() {
    super.initState();
    _load();
    // Live tracking: refresh every 10 seconds until finished
    timer = Timer.periodic(const Duration(seconds: 10), (_) {
      final s = toS(o?['status']);
      if (o != null && s != 'delivered' && s != 'cancelled') _load();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = toMap(await Api.get('orders.php', {'action': 'detail', 'id': widget.id}));
      if (mounted) {
        setState(() {
          o = d;
          error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted && o == null) setState(() => error = e.message);
    }
  }

  Future<void> _cancel() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Cancel this order?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false), child: const Text('No')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Yes, cancel',
                  style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (yes != true) return;
    setState(() => cancelling = true);
    try {
      await Api.post('orders.php', 'cancel', {'id': widget.id});
      ordersRefresh.value++;
      await _load();
      if (mounted) showMsg(context, 'Order cancelled');
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message);
    } finally {
      if (mounted) setState(() => cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = o;
    return Scaffold(
      appBar: AppBar(
          title: Text(d == null ? 'Order' : 'Order #${toS(d['order_no'])}')),
      body: d == null
          ? (error != null
              ? ErrorView(
                  message: error!,
                  onRetry: () {
                    setState(() => error = null);
                    _load();
                  })
              : const Center(child: CircularProgressIndicator()))
          : RefreshIndicator(onRefresh: _load, child: _body(d)),
    );
  }

  Widget _card(Widget child) => Card(
        elevation: 0,
        color: Colors.white,
        margin: const EdgeInsets.only(bottom: 10),
        child: Padding(padding: const EdgeInsets.all(14), child: child),
      );

  Widget _body(Map<String, dynamic> d) {
    final green = Theme.of(context).colorScheme.primary;
    final status = toS(d['status']);
    final rider = d['rider'] is Map ? toMap(d['rider']) : null;
    final items = toList(d['items']).map(toMap).toList();
    final cust = toMap(d['customer_location']);
    final custPos = LatLng(toD(cust['lat']), toD(cust['lng']));
    LatLng? riderPos;
    if (rider != null && rider['lat'] != null) {
      riderPos = LatLng(toD(rider['lat']), toD(rider['lng']));
    }
    final vat = d['vat'] is Map ? toMap(d['vat']) : null;
    final invoice = d['invoice'] is Map ? toMap(d['invoice']) : null;

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        if (widget.justPlaced && status == 'pending')
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: green.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle, color: green, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Order placed successfully!\nWe will confirm it shortly.',
                    style: TextStyle(color: green, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),

        // Status + timeline
        _card(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(toS(d['status_text']),
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: statusColor(status))),
                ),
                Text(fmtDate(toS(d['created_at'])),
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
              ],
            ),
            if (status != 'cancelled') ...[
              const SizedBox(height: 12),
              ...toList(d['timeline']).map(toMap).map((t) {
                final done = t['done'] == true;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                          done
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          color: done ? green : Colors.grey.shade400,
                          size: 22),
                      const SizedBox(width: 10),
                      Text(toS(t['text']),
                          style: TextStyle(
                              color: done ? Colors.black87 : Colors.grey,
                              fontWeight:
                                  done ? FontWeight.w600 : FontWeight.normal)),
                    ],
                  ),
                );
              }),
            ],
          ],
        )),

        // Rider
        if (rider != null)
          _card(Row(
            children: [
              CircleAvatar(
                backgroundColor: green,
                child: const Icon(Icons.two_wheeler, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(toS(rider['name']),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    Text(
                      rider['distance_km'] != null
                          ? 'Your rider is ${rider['distance_km']} km away'
                          : 'Your delivery rider',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
              IconButton.filled(
                onPressed: () => openUrl(context, 'tel:${toS(rider['phone'])}'),
                icon: const Icon(Icons.call),
              ),
            ],
          )),

        // Live map
        if (riderPos != null)
          Container(
            height: 260,
            margin: const EdgeInsets.only(bottom: 10),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: riderPos,
                  initialZoom: 14,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.tariqhussan.tariq_grocery',
                  ),
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: [riderPos, custPos],
                        color: Colors.blue,
                        strokeWidth: 3,
                      ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: custPos,
                        width: 44,
                        height: 44,
                        alignment: Alignment.topCenter,
                        child: const Icon(Icons.location_pin,
                            color: Colors.red, size: 44),
                      ),
                      Marker(
                        point: riderPos,
                        width: 40,
                        height: 40,
                        child: Container(
                          decoration: BoxDecoration(
                            color: green,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                          child: const Icon(Icons.two_wheeler,
                              color: Colors.white, size: 20),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

        // Address
        _card(Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.location_on_outlined),
            const SizedBox(width: 10),
            Expanded(child: Text(toS(d['address']))),
          ],
        )),

        // Items + bill
        _card(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Items (${items.length})',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 8),
            ...items.map((i) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      NetImage(url: toS(i['image']), width: 44, height: 44, radius: 8),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('${toS(i['name'])}  ×${toI(i['qty'])}',
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                      ),
                      Text(money(toD(i['total'])),
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                )),
            const Divider(height: 24),
            SumRow('Subtotal', money(toD(d['subtotal']))),
            SumRow(
                'Delivery fee',
                toD(d['delivery_fee']) == 0
                    ? 'FREE'
                    : money(toD(d['delivery_fee']))),
            SumRow('Total', money(toD(d['total'])), bold: true),

            // VAT breakdown (prices include VAT)
            if (vat != null) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    SumRow('Amount before VAT', money(toD(vat['net']))),
                    SumRow('VAT ${toD(vat['rate']).toStringAsFixed(0)}% (included)',
                        money(toD(vat['amount']))),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 8),
            Text(
              toS(d['payment_method']) == 'cod'
                  ? 'Cash on Delivery • ${toS(d['payment_status']) == 'paid' ? 'Paid' : 'Pay when you receive'}'
                  : 'Card • ${toS(d['payment_status'])}',
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ],
        )),

        // Tax invoice
        if (invoice != null)
          _card(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.receipt_long, color: green),
                  const SizedBox(width: 8),
                  const Text('Tax Invoice',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const Spacer(),
                  Text(toS(invoice['number']),
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              Text(toS(invoice['store_name']),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              if (toS(invoice['store_address']).isNotEmpty)
                Text(toS(invoice['store_address']),
                    style: TextStyle(color: Colors.grey.shade700)),
              if (toS(invoice['trn']).isNotEmpty)
                Text('TRN: ${toS(invoice['trn'])}',
                    style: TextStyle(color: Colors.grey.shade700)),
              if (toS(invoice['date']).isNotEmpty)
                Text('Date: ${fmtDate(toS(invoice['date']))}',
                    style: TextStyle(color: Colors.grey.shade700)),
            ],
          )),

        if (d['can_cancel'] == true)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: const BorderSide(color: Colors.red),
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: cancelling ? null : _cancel,
            icon: const Icon(Icons.close),
            label: const Text('Cancel order'),
          ),

        if (toS(d['store_phone']).isNotEmpty)
          TextButton.icon(
            onPressed: () => openUrl(context, 'tel:${toS(d['store_phone'])}'),
            icon: const Icon(Icons.support_agent),
            label: const Text('Need help? Call the store'),
          ),
      ],
    );
  }
}
