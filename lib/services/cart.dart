import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';
import 'api.dart';

class CartItem {
  Product product;
  int qty;
  CartItem(this.product, this.qty);
}

class Cart extends ChangeNotifier {
  final Map<int, CartItem> _items = {};

  List<CartItem> get items => _items.values.toList();
  bool get isEmpty => _items.isEmpty;
  int qtyOf(int id) => _items[id]?.qty ?? 0;
  int get count => _items.values.fold<int>(0, (s, i) => s + i.qty);
  double get subtotal => _items.values
      .fold<double>(0, (s, i) => s + i.product.finalPrice * i.qty);

  double get deliveryFee {
    if (StoreData.freeAbove > 0 && subtotal >= StoreData.freeAbove) return 0;
    return StoreData.deliveryFee;
  }

  double get total => subtotal + deliveryFee;

  /// Returns false if no more stock
  bool add(Product p) {
    final item = _items[p.id];
    final q = item?.qty ?? 0;
    if (q >= p.stock) return false;
    if (item == null) {
      _items[p.id] = CartItem(p, 1);
    } else {
      item.qty++;
      item.product = p;
    }
    _changed();
    return true;
  }

  void remove(int id) {
    final item = _items[id];
    if (item == null) return;
    item.qty--;
    if (item.qty <= 0) _items.remove(id);
    _changed();
  }

  void delete(int id) {
    _items.remove(id);
    _changed();
  }

  Future<void> clear() async {
    _items.clear();
    _changed();
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    final list = _items.values
        .map((i) => {'product': i.product.toJson(), 'qty': i.qty})
        .toList();
    await p.setString('cart', jsonEncode(list));
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString('cart');
    if (s == null) return;
    try {
      for (final e in toList(jsonDecode(s))) {
        final m = toMap(e);
        final prod = Product.fromJson(toMap(m['product']));
        final qty = toI(m['qty']);
        if (prod.id > 0 && qty > 0) _items[prod.id] = CartItem(prod, qty);
      }
    } catch (_) {}
  }

  /// Get latest price and stock from server.
  /// Returns messages about what changed.
  Future<List<String>> refresh() async {
    if (_items.isEmpty) return [];
    final msgs = <String>[];
    try {
      final data = await Api.get(
          'products.php', {'action': 'by_ids', 'ids': _items.keys.join(',')});
      final fresh = <int, Product>{};
      for (final p in parseProducts(data)) {
        fresh[p.id] = p;
      }
      for (final id in _items.keys.toList()) {
        final item = _items[id]!;
        final p = fresh[id];
        if (p == null || !p.inStock) {
          msgs.add('${item.product.name} is not available now');
          _items.remove(id);
          continue;
        }
        if (item.qty > p.stock) {
          msgs.add('${p.name}: only ${p.stock} left');
          item.qty = p.stock;
        }
        if (p.finalPrice != item.product.finalPrice) {
          msgs.add('${p.name}: price updated');
        }
        item.product = p;
      }
      _changed();
    } catch (_) {}
    return msgs;
  }
}
