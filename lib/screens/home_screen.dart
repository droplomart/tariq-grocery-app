import 'dart:async';

import 'package:flutter/material.dart';

import '../models.dart';
import '../services/api.dart';
import '../widgets/common.dart';
import 'product_detail_screen.dart';
import 'products_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? data;
  String? error;
  final pc = PageController();
  Timer? timer;
  int bannerPage = 0;

  @override
  void initState() {
    super.initState();
    _load();
    timer = Timer.periodic(const Duration(seconds: 4), (_) {
      final n = toList(data?['banners']).length;
      if (n > 1 && pc.hasClients) {
        bannerPage = (bannerPage + 1) % n;
        pc.animateToPage(bannerPage,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut);
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    pc.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = toMap(await Api.get('home.php'));
      StoreData.s = toMap(d['store']);
      if (mounted) {
        setState(() {
          data = d;
          error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    }
  }

  void _openSearch() => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => const ProductsScreen(title: 'Search', search: true)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.shopping_basket,
                color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(StoreData.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 18)),
            ),
          ],
        ),
        actions: [
          IconButton(onPressed: _openSearch, icon: const Icon(Icons.search)),
        ],
      ),
      body: _body(),
    );
  }

  Widget _body() {
    if (data == null) {
      if (error != null) {
        return ErrorView(
            message: error!,
            onRetry: () {
              setState(() => error = null);
              _load();
            });
      }
      return const Center(child: CircularProgressIndicator());
    }

    final banners = toList(data!['banners']);
    final cats = toList(data!['categories']);
    final offers = parseProducts(data!['offers']);
    final popular = parseProducts(data!['popular']);
    final latest = parseProducts(data!['latest']);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 20),
        children: [
          if (!StoreData.isOpen)
            _infoBar(
              Colors.red,
              Icons.store_mall_directory_outlined,
              'Store is closed now. Open ${StoreData.openTime} - ${StoreData.closeTime}',
            ),
          if (StoreData.notice.isNotEmpty)
            _infoBar(Colors.orange, Icons.campaign_outlined, StoreData.notice),

          // Search box
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: InkWell(
              onTap: _openSearch,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  children: [
                    Icon(Icons.search, color: Colors.grey.shade600),
                    const SizedBox(width: 10),
                    Text('Search rice, milk, tomato...',
                        style: TextStyle(color: Colors.grey.shade600)),
                  ],
                ),
              ),
            ),
          ),

          // Banners
          if (banners.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SizedBox(
                height: 170,
                child: PageView.builder(
                  controller: pc,
                  itemCount: banners.length,
                  onPageChanged: (i) => bannerPage = i,
                  itemBuilder: (_, i) {
                    final b = toMap(banners[i]);
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: GestureDetector(
                        onTap: () => _bannerTap(b),
                        child: NetImage(url: toS(b['image']), radius: 14),
                      ),
                    );
                  },
                ),
              ),
            ),

          // Categories
          if (cats.isNotEmpty) ...[
            _title('Categories'),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisExtent: 108,
              ),
              itemCount: cats.length,
              itemBuilder: (_, i) {
                final c = toMap(cats[i]);
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProductsScreen(
                          title: toS(c['name']), categoryId: toI(c['id'])),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Column(
                      children: [
                        NetImage(
                            url: toS(c['image']),
                            width: 62,
                            height: 62,
                            radius: 31),
                        const SizedBox(height: 6),
                        Text(toS(c['name']),
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],

          _productRow('Special offers', offers,
              () => _openList('Special offers', offer: true)),
          _productRow('Popular', popular, null),
          _productRow('New arrivals', latest,
              () => _openList('All products', sort: 'new')),

          if (cats.isEmpty && latest.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: EmptyView(
                  icon: Icons.inventory_2_outlined,
                  text: 'Products are coming soon!'),
            ),
        ],
      ),
    );
  }

  void _openList(String title, {bool offer = false, String sort = 'default'}) {
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) =>
              ProductsScreen(title: title, offer: offer, sort: sort)),
    );
  }

  void _bannerTap(Map<String, dynamic> b) {
    final type = toS(b['link_type']);
    final id = toI(b['link_id']);
    if (id <= 0) return;
    if (type == 'category') {
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => ProductsScreen(title: 'Products', categoryId: id)));
    } else if (type == 'product') {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => ProductDetailScreen(id: id)));
    }
  }

  Widget _infoBar(Color color, IconData icon, String text) => Container(
        margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withAlpha(25),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Expanded(
                child: Text(text,
                    style: TextStyle(
                        color: color, fontWeight: FontWeight.w600))),
          ],
        ),
      );

  Widget _title(String t, [VoidCallback? onSeeAll]) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 18, 6, 8),
        child: Row(
          children: [
            Expanded(
                child: Text(t,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold))),
            if (onSeeAll != null)
              TextButton(onPressed: onSeeAll, child: const Text('See all')),
          ],
        ),
      );

  Widget _productRow(String title, List<Product> list, VoidCallback? onSeeAll) {
    if (list.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(title, onSeeAll),
        SizedBox(
          height: 285,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) =>
                SizedBox(width: 160, child: ProductCard(p: list[i])),
          ),
        ),
      ],
    );
  }
}
