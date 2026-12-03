import 'package:flutter/material.dart';

import '../models.dart';
import '../services/api.dart';
import '../widgets/common.dart';
import 'cart_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final int id;
  const ProductDetailScreen({super.key, required this.id});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  Product? p;
  List<Product> related = [];
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = toMap(await Api.get(
          'products.php', {'action': 'detail', 'id': widget.id}));
      if (!mounted) return;
      setState(() {
        p = Product.fromJson(toMap(d['product']));
        related = parseProducts(d['related']);
        error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.primary;
    final pr = p;

    return Scaffold(
      appBar: AppBar(actions: const [CartIconButton()]),
      body: pr == null
          ? (error != null
              ? ErrorView(
                  message: error!,
                  onRetry: () {
                    setState(() => error = null);
                    _load();
                  })
              : const Center(child: CircularProgressIndicator()))
          : ListView(
              padding: const EdgeInsets.only(bottom: 20),
              children: [
                Container(
                  color: Colors.white,
                  child: AspectRatio(
                    aspectRatio: 1.2,
                    child: NetImage(url: pr.image, radius: 0, fit: BoxFit.contain),
                  ),
                ),
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pr.name,
                          style: const TextStyle(
                              fontSize: 21, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(pr.unit,
                          style: TextStyle(
                              color: Colors.grey.shade600, fontSize: 15)),
                      const SizedBox(height: 12),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        children: [
                          Text(money(pr.finalPrice),
                              style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: green)),
                          if (pr.salePrice != null)
                            Text(money(pr.price),
                                style: TextStyle(
                                    fontSize: 15,
                                    color: Colors.grey.shade500,
                                    decoration: TextDecoration.lineThrough)),
                          if (pr.discount > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(6)),
                              child: Text('${pr.discount}% OFF',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (!pr.inStock)
                        const Text('Out of stock',
                            style: TextStyle(
                                color: Colors.red, fontWeight: FontWeight.w600))
                      else if (pr.stock <= 5)
                        Text('Only ${pr.stock} left!',
                            style: const TextStyle(
                                color: Colors.orange,
                                fontWeight: FontWeight.w600)),
                      if (pr.description.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        const Text('About this product',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15)),
                        const SizedBox(height: 6),
                        Text(pr.description,
                            style: TextStyle(
                                color: Colors.grey.shade800, height: 1.4)),
                      ],
                    ],
                  ),
                ),
                if (related.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(14, 18, 14, 8),
                    child: Text('You may also like',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                  ),
                  SizedBox(
                    height: 285,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: related.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (_, i) =>
                          SizedBox(width: 160, child: ProductCard(p: related[i])),
                    ),
                  ),
                ],
              ],
            ),
      bottomNavigationBar: pr == null
          ? null
          : SafeArea(
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(child: QtyButton(product: pr, height: 48)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const CartScreen())),
                          icon: const Icon(Icons.shopping_cart_outlined),
                          label: const Text('View cart'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
