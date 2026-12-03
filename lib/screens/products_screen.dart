import 'dart:async';

import 'package:flutter/material.dart';

import '../models.dart';
import '../services/api.dart';
import '../widgets/common.dart';

class ProductsScreen extends StatefulWidget {
  final String title;
  final int? categoryId;
  final bool offer;
  final bool search;
  final String sort;

  const ProductsScreen({
    super.key,
    required this.title,
    this.categoryId,
    this.offer = false,
    this.search = false,
    this.sort = 'default',
  });

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final sc = ScrollController();
  final tc = TextEditingController();
  List<Product> items = [];
  int page = 1;
  bool hasMore = true;
  bool loading = false;
  String? error;
  String q = '';
  late String sort;
  String? title;
  Timer? debounce;
  int _req = 0;

  @override
  void initState() {
    super.initState();
    sort = widget.sort;
    sc.addListener(() {
      if (sc.position.pixels > sc.position.maxScrollExtent - 400) _load();
    });
    if (!widget.search) _load(reset: true);
  }

  @override
  void dispose() {
    debounce?.cancel();
    sc.dispose();
    tc.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      _req++;
      page = 1;
      hasMore = true;
      items = [];
      loading = false;
    }
    if (loading || !hasMore) return;
    if (widget.search && q.isEmpty) return;
    final req = _req;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final d = toMap(await Api.get('products.php', {
        'category_id': widget.categoryId,
        'q': q,
        'sort': sort,
        'offer': widget.offer ? 1 : null,
        'page': page,
      }));
      if (!mounted || req != _req) return;
      setState(() {
        items.addAll(parseProducts(d['items']));
        hasMore = d['has_more'] == true;
        page++;
        loading = false;
        if (toS(d['category_name']).isNotEmpty) title = toS(d['category_name']);
      });
    } on ApiException catch (e) {
      if (!mounted || req != _req) return;
      setState(() {
        error = e.message;
        loading = false;
      });
    }
  }

  void _onSearch(String v) {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 400), () {
      q = v.trim();
      if (q.isEmpty) {
        setState(() {
          _req++;
          items = [];
          loading = false;
        });
      } else {
        _load(reset: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: widget.search
            ? TextField(
                controller: tc,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: _onSearch,
                onSubmitted: _onSearch,
                decoration: const InputDecoration(
                  hintText: 'Search products...',
                  border: InputBorder.none,
                  filled: false,
                ),
              )
            : Text(title ?? widget.title),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            initialValue: sort,
            onSelected: (v) {
              sort = v;
              _load(reset: true);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'default', child: Text('Recommended')),
              PopupMenuItem(value: 'price_low', child: Text('Price: low to high')),
              PopupMenuItem(value: 'price_high', child: Text('Price: high to low')),
              PopupMenuItem(value: 'new', child: Text('Newest')),
            ],
          ),
          const CartIconButton(),
        ],
      ),
      body: _body(),
    );
  }

  Widget _body() {
    if (items.isEmpty) {
      if (loading) return const Center(child: CircularProgressIndicator());
      if (error != null) {
        return ErrorView(message: error!, onRetry: () => _load(reset: true));
      }
      if (widget.search && q.isEmpty) {
        return const EmptyView(
            icon: Icons.search, text: 'Type the name of a product');
      }
      return const EmptyView(
          icon: Icons.inventory_2_outlined, text: 'No products found');
    }
    return Column(
      children: [
        Expanded(
          child: GridView.builder(
            controller: sc,
            padding: const EdgeInsets.all(10),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 285,
            ),
            itemCount: items.length,
            itemBuilder: (_, i) => ProductCard(p: items[i]),
          ),
        ),
        if (loading) const LinearProgressIndicator(),
      ],
    );
  }
}
