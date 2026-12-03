import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models.dart';
import '../screens/cart_screen.dart';
import '../screens/login_screen.dart';
import '../screens/product_detail_screen.dart';
import '../services/cart.dart';

void showMsg(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

Future<void> openUrl(BuildContext context, String url) async {
  bool ok = false;
  try {
    ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) showMsg(context, 'Could not open');
}

String waNumber(String phone) => phone.replaceAll(RegExp(r'[^0-9]'), '');

Color statusColor(String s) {
  switch (s) {
    case 'pending':
      return Colors.orange;
    case 'confirmed':
      return Colors.blue;
    case 'assigned':
      return Colors.indigo;
    case 'picked':
      return Colors.purple;
    case 'on_the_way':
      return Colors.teal;
    case 'delivered':
      return Colors.green;
    case 'cancelled':
      return Colors.red;
  }
  return Colors.grey;
}

class StatusPill extends StatelessWidget {
  final String status;
  final String text;
  const StatusPill({super.key, required this.status, required this.text});

  @override
  Widget build(BuildContext context) {
    final c = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: c.withAlpha(30), borderRadius: BorderRadius.circular(20)),
      child: Text(text,
          style:
              TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }
}

class NetImage extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final double radius;
  final BoxFit fit;

  const NetImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.radius = 10,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final ph = Container(
      width: width,
      height: height,
      color: Colors.grey.shade100,
      alignment: Alignment.center,
      child: Icon(Icons.shopping_basket_outlined, color: Colors.grey.shade400),
    );
    final Widget img = url.isEmpty
        ? ph
        : CachedNetworkImage(
            imageUrl: url,
            width: width,
            height: height,
            fit: fit,
            placeholder: (c, u) => ph,
            errorWidget: (c, u, e) => ph,
          );
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: img);
  }
}

/// ADD button that turns into  -  qty  +
class QtyButton extends StatelessWidget {
  final Product product;
  final double height;
  const QtyButton({super.key, required this.product, this.height = 34});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<Cart>();
    final q = cart.qtyOf(product.id);
    final green = Theme.of(context).colorScheme.primary;

    if (!product.inStock) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text('Out of stock',
              style: TextStyle(
                  color: Colors.red.shade400,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ),
      );
    }

    if (q == 0) {
      return SizedBox(
        width: double.infinity,
        height: height,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            side: BorderSide(color: green),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: () => cart.add(product),
          child:
              const Text('ADD', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      );
    }

    return Container(
      height: height,
      decoration: BoxDecoration(
          color: green, borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          _btn(Icons.remove, () => cart.remove(product.id)),
          Expanded(
            child: Center(
              child: Text('$q',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15)),
            ),
          ),
          _btn(Icons.add, () {
            if (!cart.add(product)) {
              showMsg(context, 'Only ${product.stock} available');
            }
          }),
        ],
      ),
    );
  }

  Widget _btn(IconData icon, VoidCallback onTap) => InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: double.infinity,
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      );
}

class ProductCard extends StatelessWidget {
  final Product p;
  const ProductCard({super.key, required this.p});

  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.primary;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ProductDetailScreen(id: p.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(child: NetImage(url: p.image, radius: 8)),
                    if (p.discount > 0)
                      Positioned(
                        left: 0,
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('${p.discount}% OFF',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 34,
                child: Text(p.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13, height: 1.25)),
              ),
              Text(p.unit,
                  maxLines: 1,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(money(p.finalPrice),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: green,
                            fontSize: 14)),
                  ),
                  if (p.salePrice != null) ...[
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(money(p.price),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              decoration: TextDecoration.lineThrough,
                              color: Colors.grey.shade500,
                              fontSize: 11)),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              QtyButton(product: p),
            ],
          ),
        ),
      ),
    );
  }
}

class CartIconButton extends StatelessWidget {
  const CartIconButton({super.key});

  @override
  Widget build(BuildContext context) {
    final count = context.watch<Cart>().count;
    return IconButton(
      onPressed: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const CartScreen())),
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: const Icon(Icons.shopping_cart_outlined),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  final IconData icon;
  final String text;
  final String? buttonText;
  final VoidCallback? onButton;
  const EmptyView({
    super.key,
    required this.icon,
    required this.text,
    this.buttonText,
    this.onButton,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 72, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(text,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey.shade700)),
            if (buttonText != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onButton, child: Text(buttonText!)),
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorView({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => EmptyView(
        icon: Icons.wifi_off_rounded,
        text: message,
        buttonText: 'Try again',
        onButton: onRetry,
      );
}

class LoginPrompt extends StatelessWidget {
  final String text;
  const LoginPrompt({super.key, this.text = 'Please login to continue'});

  @override
  Widget build(BuildContext context) => EmptyView(
        icon: Icons.lock_outline_rounded,
        text: text,
        buttonText: 'Login / Register',
        onButton: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const LoginScreen())),
      );
}

class SumRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const SumRow(this.label, this.value, {super.key, this.bold = false});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
        fontSize: bold ? 17 : 14,
        fontWeight: bold ? FontWeight.bold : FontWeight.normal);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
