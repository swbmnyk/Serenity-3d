import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'cart_provider.dart';
import 'payment_option_screen.dart';
import 'menu_api.dart';

class CartScreen extends StatefulWidget {
  final String? canteenName;
  final String? canteenId;

  const CartScreen({super.key, this.canteenName, this.canteenId});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _isVerifying = false;

  Future<void> _handleCheckout(BuildContext context, CartProvider cart) async {
    if (widget.canteenId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error: Missing canteen information")));
      return;
    }

    setState(() => _isVerifying = true);

    try {

      final canteens = await MenuApi.fetchCanteens();
      final myCanteen = canteens.firstWhere(
        (c) => c['id'] == widget.canteenId, 
        orElse: () => null
      );
      if (myCanteen != null && myCanteen['status'] == 'Closed') {
        cart.clearCart();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("This canteen is currently closed. Your cart has been cleared."),
              backgroundColor: Colors.redAccent,
              duration: Duration(seconds: 3),
            ),
          );
          Navigator.pop(context);
        }
        return;
      }

      final sections = await MenuApi.fetchMenu(widget.canteenId!);

      final List<dynamic> allItems = [];
      for (var section in sections) {
        allItems.addAll(section['items']);
      }

      final List<String> unavailableNames = [];
      final cartItems = List<CartItem>.from(cart.items);

      for (var cartItem in cartItems) {
        final freshItem = allItems.cast<dynamic>().firstWhere(
          (i) => i['id'] == cartItem.id, 
          orElse: () => null
        );

        if (freshItem == null || !(freshItem['isAvailable'] ?? true)) {
          unavailableNames.add(cartItem.name);
          cart.removeItem(cartItem.id); 
        }
      }

      if (unavailableNames.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Sorry, ${unavailableNames.join(', ')} no longer available. Removed from cart."),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
        setState(() => _isVerifying = false);
        return; 
      }

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PaymentOptionScreen(
              canteen: widget.canteenName ?? 'Campus Canteen',
              canteenId: widget.canteenId!,
              items: cart.toOrderItemsMap(),
              totalAmount: cart.totalAmount,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Verification failed: $e")));
      }
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Cart'),
        centerTitle: true,
      ),
      body: cart.totalItems == 0
          ? _buildEmptyState(theme)
          : Column(
              children: [

                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                  color: theme.colorScheme.primary.withOpacity(0.05),
                  child: Text(
                    'Ordering from: ${widget.canteenName ?? "Campus Canteen"}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: cart.items.length,
                    itemBuilder: (context, i) {
                      final item = cart.items[i];
                      return _CartItemTile(item: item);
                    },
                  ),
                ),

                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: isDark
                        ? theme.colorScheme.surface
                        : Colors.white,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(30)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 20,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Grand Total',
                                style: theme.textTheme.titleMedium),
                            Text(
                              '₹${cart.totalAmount}',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _isVerifying ? null : () => _handleCheckout(context, cart),
                            child: _isVerifying 
                                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                                : const Text('Proceed to Checkout'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_cart_outlined,
              size: 80,
              color: theme.hintColor.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text('Your cart is empty',
              style: theme.textTheme.titleMedium
                  ?.copyWith(color: theme.hintColor)),
        ],
      ),
    );
  }
}

class _CartItemTile extends StatelessWidget {
  final CartItem item;
  const _CartItemTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? theme.colorScheme.surface
            : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark
                ? Colors.white10
                : Colors.grey.shade100),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
                const SizedBox(height: 4),
                Text('₹${item.price} per unit',
                    style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                onPressed: () => context
                    .read<CartProvider>()
                    .removeSingle(item.id),
                icon: const Icon(Icons.remove_circle_outline,
                    size: 20),
              ),
              Text('${item.qty}',
                  style:
                      const TextStyle(fontWeight: FontWeight.bold)),
              IconButton(
                onPressed: () => context
                    .read<CartProvider>()
                    .addItem(item.id, item.name, item.price),
                icon: const Icon(Icons.add_circle_outline,
                    size: 20),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => context
                    .read<CartProvider>()
                    .removeItem(item.id),
                icon: const Icon(Icons.delete_outline,
                    color: Colors.redAccent,
                    size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
