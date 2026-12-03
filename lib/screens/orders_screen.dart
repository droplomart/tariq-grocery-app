import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../services/api.dart';
import '../services/auth.dart';
import '../widgets/common.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  List<Map<String, dynamic>> list = [];
  bool loading = false;
  bool loaded = false;
  bool hasMore = false;
  int page = 1;
  String? error;

  @override
  void initState() {
    super.initState();
    ordersRefresh.addListener(_reload);
  }

  @override
  void dispose() {
    ordersRefresh.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    if (!context.read<Auth>().loggedIn) return;
    page = 1;
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final d = toMap(await Api.get('orders.php', {'action': 'list', 'page': page}));
      if (!mounted) return;
      setState(() {
        final items = toList(d['items']).map(toMap).toList();
        if (reset) list = [];
        list.addAll(items);
        hasMore = d['has_more'] == true;
        page++;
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

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.watch<Auth>().loggedIn;
    if (!loggedIn) {
      loaded = false;
      list = [];
      return Scaffold(
        appBar: AppBar(title: const Text('My Orders')),
        body: const LoginPrompt(text: 'Login to see your orders'),
      );
    }
    if (!loaded) {
      loaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
    }

    Widget body;
    if (list.isEmpty && loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (list.isEmpty && error != null) {
      body = ErrorView(message: error!, onRetry: _reload);
    } else if (list.isEmpty) {
      body = RefreshIndicator(
        onRefresh: () async => _reload(),
        child: ListView(
          children: const [
            SizedBox(height: 120),
            EmptyView(icon: Icons.receipt_long_outlined, text: 'No orders yet'),
          ],
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: () async => _reload(),
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            ...list.map((o) => Card(
                  elevation: 0,
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => OrderDetailScreen(id: toI(o['id']))),
                    ),
                    title: Text('#${toS(o['order_no'])}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                        '${toI(o['item_count'])} items  •  ${fmtDate(toS(o['created_at']))}'),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(money(toD(o['total'])),
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        StatusPill(
                            status: toS(o['status']),
                            text: toS(o['status_text'])),
                      ],
                    ),
                  ),
                )),
            if (hasMore)
              TextButton(
                onPressed: loading ? null : () => _load(),
                child: Text(loading ? 'Loading...' : 'Load more'),
              ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My Orders')),
      body: body,
    );
  }
}
