import 'package:flutter/foundation.dart';

double toD(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

int toI(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? 0;
}

String toS(dynamic v) => v == null ? '' : v.toString();

Map<String, dynamic> toMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<dynamic> toList(dynamic v) => v is List ? v : <dynamic>[];

/// Orders tab listens to this to reload.
final ordersRefresh = ValueNotifier<int>(0);

/// Store settings that come from home.php
class StoreData {
  static Map<String, dynamic> s = {};

  static String get name =>
      toS(s['name']).isEmpty ? 'Tariq Hussan Grocery' : toS(s['name']);
  static String get currency =>
      toS(s['currency']).isEmpty ? 'AED' : toS(s['currency']);
  static double get deliveryFee => toD(s['delivery_fee']);
  static double get freeAbove => toD(s['free_delivery_above']);
  static double get minOrder => toD(s['min_order']);
  static bool get isOpen => s['is_open'] != false;
  static String get phone => toS(s['phone']);
  static String get whatsapp => toS(s['whatsapp']);
  static String get address => toS(s['address']);
  static String get openTime => toS(s['open_time']);
  static String get closeTime => toS(s['close_time']);
  static String get notice => toS(s['notice']);
  static double get lat => toD(s['lat']);
  static double get lng => toD(s['lng']);
}

String money(num v) => '${StoreData.currency} ${v.toStringAsFixed(2)}';

String fmtDate(String s) {
  final d = DateTime.tryParse(s.replaceFirst(' ', 'T'));
  if (d == null) return s;
  const m = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final ap = d.hour < 12 ? 'AM' : 'PM';
  return '${d.day} ${m[d.month - 1]} ${d.year}, $h:${d.minute.toString().padLeft(2, '0')} $ap';
}

class Product {
  final int id;
  final int categoryId;
  final String name;
  final String description;
  final String image;
  final String unit;
  final double price;
  final double? salePrice;
  final double finalPrice;
  final int discount;
  final int stock;

  Product({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.image,
    required this.unit,
    required this.price,
    required this.salePrice,
    required this.finalPrice,
    required this.discount,
    required this.stock,
  });

  bool get inStock => stock > 0;

  factory Product.fromJson(Map<String, dynamic> j) {
    final price = toD(j['price']);
    final sale = j['sale_price'] == null ? null : toD(j['sale_price']);
    final fin = toD(j['final_price']);
    return Product(
      id: toI(j['id']),
      categoryId: toI(j['category_id']),
      name: toS(j['name']),
      description: toS(j['description']),
      image: toS(j['image']),
      unit: toS(j['unit']),
      price: price,
      salePrice: sale,
      finalPrice: fin > 0 ? fin : (sale ?? price),
      discount: toI(j['discount']),
      stock: toI(j['stock']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'category_id': categoryId,
        'name': name,
        'description': description,
        'image': image,
        'unit': unit,
        'price': price,
        'sale_price': salePrice,
        'final_price': finalPrice,
        'discount': discount,
        'stock': stock,
      };
}

List<Product> parseProducts(dynamic list) =>
    toList(list).map((e) => Product.fromJson(toMap(e))).toList();

class Address {
  final int id;
  final String label;
  final String area;
  final String building;
  final String flat;
  final String details;
  final double lat;
  final double lng;
  final String full;
  final double distanceKm;
  final bool inArea;

  Address({
    required this.id,
    required this.label,
    required this.area,
    required this.building,
    required this.flat,
    required this.details,
    required this.lat,
    required this.lng,
    required this.full,
    required this.distanceKm,
    required this.inArea,
  });

  factory Address.fromJson(Map<String, dynamic> j) => Address(
        id: toI(j['id']),
        label: toS(j['label']),
        area: toS(j['area']),
        building: toS(j['building']),
        flat: toS(j['flat']),
        details: toS(j['details']),
        lat: toD(j['lat']),
        lng: toD(j['lng']),
        full: toS(j['full']),
        distanceKm: toD(j['distance_km']),
        inArea: j['in_area'] == true,
      );
}
