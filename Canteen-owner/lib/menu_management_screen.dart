import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'admin_provider.dart';
import 'theme_provider.dart';
import 'dart:ui';

class MenuManagementScreen extends StatefulWidget {
  const MenuManagementScreen({super.key});

  @override
  State<MenuManagementScreen> createState() => _MenuManagementScreenState();
}

class _MenuManagementScreenState extends State<MenuManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().fetchMenu();
    });
  }

  void _showAddItemDialog(String? initialCategory) {
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    final categoryController = TextEditingController(text: initialCategory);
    bool isVeg = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (ct) => StatefulBuilder(
        builder: (context, setDialogState) => Container(
          padding: EdgeInsets.fromLTRB(32, 32, 32, MediaQuery.of(ct).viewInsets.bottom + 32),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(initialCategory == null ? 'New Menu Item' : 'Add to $initialCategory', 
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24)),
                const SizedBox(height: 24),
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Food Name',
                    prefixIcon: const Icon(Icons.fastfood_rounded),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Price (₹)',
                    prefixIcon: const Icon(Icons.payments_rounded),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
                if (initialCategory == null) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: categoryController,
                    decoration: InputDecoration(
                      labelText: 'Category',
                      prefixIcon: const Icon(Icons.category_rounded),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('Veg Item?', style: TextStyle(fontWeight: FontWeight.bold)),
                    const Spacer(),
                    Switch(value: isVeg, activeColor: Colors.green, onChanged: (v) => setDialogState(() => isVeg = v)),
                  ],
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    onPressed: () async {
                      final name = nameController.text.trim();
                      final price = double.tryParse(priceController.text.trim());
                      final cat = categoryController.text.trim();
                      if (name.isEmpty || price == null || cat.isEmpty) return;

                      final success = await context.read<AdminProvider>().addMenuItem(category: cat, name: name, price: price, isVeg: isVeg);
                      if (success && mounted) Navigator.pop(context);
                    },
                    child: const Text('Add Item To Menu', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showEditItemDialog(dynamic item) {
    final mongoId = item['_id'] as String;
    final nameController = TextEditingController(text: item['name']);
    final priceController = TextEditingController(text: item['price'].toString());
    bool isVeg = item['isVeg'] ?? true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (ct) => StatefulBuilder(
        builder: (context, setDialogState) => Container(
          padding: EdgeInsets.fromLTRB(32, 32, 32, MediaQuery.of(ct).viewInsets.bottom + 32),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Edit Item', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24)),
                const SizedBox(height: 24),
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Food Name',
                    prefixIcon: const Icon(Icons.fastfood_rounded),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Price (₹)',
                    prefixIcon: const Icon(Icons.payments_rounded),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('Veg Item?', style: TextStyle(fontWeight: FontWeight.bold)),
                    const Spacer(),
                    Switch(value: isVeg, activeColor: Colors.green, onChanged: (v) => setDialogState(() => isVeg = v)),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary, 
                      foregroundColor: Colors.white, 
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () async {
                      final name = nameController.text.trim();
                      final price = double.tryParse(priceController.text.trim());
                      if (name.isEmpty || price == null) return;

                      final success = await context.read<AdminProvider>().updateMenuItem(
                        mongoId: mongoId,
                        name: name,
                        price: price,
                        isVeg: isVeg,
                      );
                      if (success && mounted) Navigator.pop(context);
                    },
                    child: const Text('Update Item', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
                Text('Danger Zone', style: TextStyle(color: Colors.red.shade800, fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: () => _showDeleteConfirmation(mongoId, item['name']),
                    icon: const Icon(Icons.delete_forever_rounded, color: Colors.red),
                    label: const Text('Remove from Menu', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.all(16),
                      backgroundColor: Colors.red.withOpacity(0.05),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirmation(String mongoId, String name) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Delete Item?', style: TextStyle(fontWeight: FontWeight.w900, color: Colors.red)),
        content: Text('Are you sure you want to remove "$name" from the menu?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Keep It')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () async {
              Navigator.pop(ctx); 
              Navigator.pop(context); 
              await context.read<AdminProvider>().deleteMenuItem(mongoId);
            },
            child: const Text('Yes, Delete'),
          ),
        ],
      ),
    );
  }

  void _showEditPackagingFeeDialog(AdminProvider provider) {
    final controller = TextEditingController(text: provider.packagingFee.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Edit Packaging Fee', style: TextStyle(fontWeight: FontWeight.w900)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Fee (₹)',
            prefixIcon: const Icon(Icons.payments_rounded),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              final fee = int.tryParse(controller.text.trim()) ?? 0;
              provider.updatePackagingFee(fee);
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  String? _selectedCategory;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return PopScope(
      canPop: _selectedCategory == null,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_selectedCategory != null) {
          setState(() {
            _selectedCategory = null;
            _searchQuery = '';
          });
        }
      },
      child: Scaffold(
        backgroundColor: theme.colorScheme.surface,
        body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            leading: _selectedCategory != null 
              ? IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => setState(() => _selectedCategory = null))
              : null,
            title: Text(_selectedCategory ?? '${provider.canteen ?? ''} Menu'.trim(), style: const TextStyle(fontWeight: FontWeight.w900)),
            backgroundColor: theme.colorScheme.surface,
            surfaceTintColor: theme.colorScheme.surface,
            actions: [
              IconButton(
                icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded, color: Colors.amber),
                onPressed: () => context.read<ThemeProvider>().toggleTheme(),
                tooltip: 'Toggle Theme',
              ),
              IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: () => provider.fetchMenu()),
            ],
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: TextField(
                onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
                decoration: InputDecoration(
                  hintText: _selectedCategory == null ? 'Search across all categories...' : 'Search items in $_selectedCategory...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: isDark ? Colors.white10 : Colors.grey.shade100,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
            ),
          ),

          if (_selectedCategory == null && _searchQuery.isEmpty) ...[
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: provider.canteenStatus == 'Open' ? Colors.green.withOpacity(0.08) : Colors.red.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: provider.canteenStatus == 'Open' ? Colors.green.withOpacity(0.4) : Colors.red.withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: provider.canteenStatus == 'Open' ? Colors.green : Colors.red,
                      radius: 20,
                      child: Icon(provider.canteenStatus == 'Open' ? Icons.check_rounded : Icons.lock_rounded, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Canteen Status', style: TextStyle(color: theme.hintColor, fontWeight: FontWeight.bold, fontSize: 12)),
                          Text(provider.canteenStatus == 'Open' ? 'OPEN FOR ORDERS' : 'CLOSED', 
                               style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: -0.5)),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: provider.canteenStatus == 'Open',
                      activeColor: Colors.green,
                      onChanged: (v) => provider.updateCanteenStatus(v ? 'Open' : 'Closed'),
                    ),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.amber.withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Colors.amber,
                      radius: 20,
                      child: Icon(Icons.inventory_2_rounded, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Packaging Fee', style: TextStyle(color: theme.hintColor, fontWeight: FontWeight.bold, fontSize: 12)),
                          Text('₹${provider.packagingFee}', 
                               style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: -0.5)),
                          const Text('Applied to Takeaway & Delivery only', style: TextStyle(fontSize: 10, color: Colors.grey)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_rounded, color: Colors.amber),
                      onPressed: () => _showEditPackagingFeeDialog(provider),
                    ),
                  ],
                ),
              ),
            ),

            if (_searchQuery.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded, size: 14, color: Colors.grey),
                      SizedBox(width: 8),
                      Text('Drag handles ⠿ to reorder categories', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
              ),

            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverReorderableList(
                itemCount: provider.menuSections.length,
                onReorder: (oldIdx, newIdx) {
                  provider.reorderSections(oldIdx, newIdx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Category order updated'), duration: Duration(seconds: 1)),
                  );
                },
                proxyDecorator: (child, index, animation) {
                  return AnimatedBuilder(
                    animation: animation,
                    builder: (context, child) {
                      final double animValue = Curves.easeInOut.transform(animation.value);
                      final double elevation = lerpDouble(0, 6, animValue)!;
                      return Material(
                        elevation: elevation,
                        color: Colors.transparent,
                        child: child,
                      );
                    },
                    child: child,
                  );
                },
                itemBuilder: (context, index) {
                  final section = provider.menuSections[index];
                  final List items = section['items'] ?? [];
                  final isCatAvailable = items.any((i) => i['isAvailable'] ?? true);

                  return _SectionSummaryCard(
                    key: ValueKey('section_${section['title']}'),
                    index: index,
                    title: section['title'],
                    isAvailable: isCatAvailable,
                    itemCount: items.length,
                    onTap: () => setState(() {
                      _selectedCategory = section['title'];
                      _searchQuery = '';
                    }),
                    onToggle: (v) async {
                      final success = await provider.toggleCategoryAvailability(section['title'], v);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(success ? 'Category "${section['title']}" ${v ? 'enabled' : 'disabled'}' : 'Failed to update category')),
                        );
                      }
                    },
                  );
                },
              ),
            ),
          ] else if (_selectedCategory == null && _searchQuery.isNotEmpty) ...[

            Builder(builder: (context) {
              final List<dynamic> allItems = [];
              for (var section in provider.menuSections) {
                allItems.addAll(section['items'] as List);
              }
              final filtered = allItems.where((item) => item['name'].toString().toLowerCase().contains(_searchQuery)).toList();

              if (filtered.isEmpty) {
                return const SliverFillRemaining(child: Center(child: Text('No items found across categories.')));
              }

              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final item = filtered[index];
                        return _ItemManagementTile(
                          key: ValueKey('global_${item['_id']}'),
                          index: index,
                          item: item,
                          onEdit: () => _showEditItemDialog(item),
                          onToggle: (v) => provider.updateItemAvailability(item['_id'], v),
                        );
                    },
                    childCount: filtered.length,
                  ),
                ),
              );
            }),
          ] else ...[

            Builder(builder: (context) {
              final section = provider.menuSections.firstWhere((s) => s['title'] == _selectedCategory, orElse: () => {'items': []});
              final items = (section['items'] as List).where((item) => item['name'].toString().toLowerCase().contains(_searchQuery)).toList();

              if (items.isEmpty) {
                return const SliverFillRemaining(child: Center(child: Text('No items found in this category.')));
              }

              final isSearching = _searchQuery.isNotEmpty;

              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: isSearching 
                  ? SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _ItemManagementTile(
                          key: ValueKey('search_${items[index]['_id']}'),
                          index: index,
                          item: items[index],
                          onEdit: () => _showEditItemDialog(items[index]),
                          onToggle: (v) => provider.updateItemAvailability(items[index]['_id'], v),
                        ),
                        childCount: items.length,
                      ),
                    )
                  : SliverReorderableList(
                      itemCount: items.length,
                      onReorder: (oldIdx, newIdx) {
                        provider.reorderItemsWithinCategory(_selectedCategory!, oldIdx, newIdx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Item order updated'), duration: Duration(seconds: 1)),
                        );
                      },
                      proxyDecorator: (child, index, animation) {
                        return AnimatedBuilder(
                          animation: animation,
                          builder: (context, child) {
                            final double animValue = Curves.easeInOut.transform(animation.value);
                            final double elevation = lerpDouble(0, 6, animValue)!;
                            return Material(
                              elevation: elevation,
                              color: Colors.transparent,
                              child: child,
                            );
                          },
                          child: child,
                        );
                      },
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _ItemManagementTile(
                          key: ValueKey('item_${item['_id']}'),
                          index: index,
                          item: item,
                          onEdit: () => _showEditItemDialog(item),
                          onToggle: (v) => provider.updateItemAvailability(item['_id'], v),
                        );
                      },
                    ),
              );
            }),
          ],

          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddItemDialog(_selectedCategory),
        label: Text(_selectedCategory == null ? 'Add Category' : 'Add Item', style: const TextStyle(fontWeight: FontWeight.bold)),
        icon: const Icon(Icons.add_rounded),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
  );
}
}

class _SectionSummaryCard extends StatelessWidget {
  final int index;
  final String title;
  final int itemCount;
  final bool isAvailable;
  final VoidCallback onTap;
  final Function(bool) onToggle;

  const _SectionSummaryCard({required super.key, required this.index, required this.title, required this.itemCount, required this.isAvailable, required this.onTap, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Opacity(
        opacity: isAvailable ? 1.0 : 0.5,
        child: Material(
          color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isAvailable ? Colors.indigo.withOpacity(0.1) : Colors.grey.withOpacity(0.1), 
                      borderRadius: BorderRadius.circular(16)
                    ),
                    child: Icon(Icons.category_rounded, color: isAvailable ? Colors.indigo : Colors.grey),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, decoration: isAvailable ? null : TextDecoration.lineThrough)),
                        Text('$itemCount Items', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: isAvailable, 
                    activeColor: Colors.green,
                    onChanged: onToggle,
                  ),
                  const SizedBox(width: 8),
                  ReorderableDragStartListener(
                    index: index,
                    child: const Icon(Icons.drag_indicator_rounded, color: Colors.grey, size: 24),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemManagementTile extends StatelessWidget {
  final int index;
  final dynamic item;
  final VoidCallback onEdit;
  final Function(bool) onToggle;

  const _ItemManagementTile({required super.key, required this.index, required this.item, required this.onEdit, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isVeg = item['isVeg'] ?? true;
    final isAvailable = item['isAvailable'] ?? true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Opacity(
        opacity: isAvailable ? 1.0 : 0.5,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.03) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: isDark ? Colors.white10 : Colors.grey.withOpacity(0.1)),
          ),
          child: Row(
            children: [
              Container(
                width: 12, height: 12,
                decoration: BoxDecoration(border: Border.all(color: isVeg ? Colors.green : Colors.red, width: 2), borderRadius: BorderRadius.circular(3)),
                child: Center(child: Icon(Icons.circle, color: isVeg ? Colors.green : Colors.red, size: 6)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item['name'], style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, decoration: isAvailable ? null : TextDecoration.lineThrough)),
                    Text('₹${item['price']}', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w900, fontSize: 14)),
                  ],
                ),
              ),
              Switch.adaptive(
                value: isAvailable,
                onChanged: onToggle,
                activeColor: Colors.green,
              ),
              IconButton(icon: const Icon(Icons.edit_rounded, size: 20), onPressed: onEdit),
              ReorderableDragStartListener(
                index: index,
                child: const Icon(Icons.drag_indicator_rounded, color: Colors.grey, size: 24),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

