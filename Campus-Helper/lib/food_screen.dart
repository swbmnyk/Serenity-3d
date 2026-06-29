import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'cart_provider.dart';
import 'cart_screen.dart';
import 'order_history_screen.dart';
import 'auth_provider.dart';
import 'auth_screen.dart';
import 'menu_api.dart';
import 'dart:async';

class FoodScreen extends StatefulWidget {
  const FoodScreen({super.key});

  @override
  State<FoodScreen> createState() => _FoodScreenState();
}

class _FoodScreenState extends State<FoodScreen> {
  List<dynamic> _canteens = [];
  bool _loading = true;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _fetchCanteens();
    _refreshTimer = Timer.periodic(const Duration(seconds: 7), (_) {
      _fetchCanteens(silent: true);
    });
  }

  Future<void> _fetchCanteens({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final newData = await MenuApi.fetchCanteens();
      if (mounted) {
        setState(() {
          newData.sort((a, b) {
            final aOpen = a['status'] == 'Open' ? 0 : 1;
            final bOpen = b['status'] == 'Open' ? 0 : 1;
            if (aOpen != bOpen) return aOpen.compareTo(bOpen);
            return (a['name'] as String).compareTo(b['name'] as String);
          });
          _canteens = newData;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Fetch canteens failed: $e');
      if (!silent && mounted) setState(() => _loading = false);
    }
  }

  Future<void> _silentRefresh() => _fetchCanteens(silent: true);

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final auth = context.watch<AuthProvider>();
    final isGuest = auth.status == AuthStatus.guest;

    final Color bgColor = theme.colorScheme.surface;

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [

              SliverAppBar(
                expandedHeight: 130,
                floating: false,
                pinned: true,
                elevation: 0,
                backgroundColor: bgColor,
                surfaceTintColor: bgColor,
                flexibleSpace: FlexibleSpaceBar(
                  collapseMode: CollapseMode.pin,
                  background: Container(
                    color: bgColor,
                    padding: const EdgeInsets.fromLTRB(20, 60, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "KGP Eats",
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                        Text(
                          "Canteens & Night Mess",
                          style: TextStyle(
                            color: theme.hintColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              if (_loading)
                 const SliverFillRemaining(
                   child: Center(child: CircularProgressIndicator(color: Color(0xFF6366F1))),
                 )
              else if (_canteens.isEmpty)
                 const SliverFillRemaining(
                   child: Center(child: Text("No canteens available")),
                 )
              else
                 SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _CanteenCard(data: _canteens[index]),
                        childCount: _canteens.length,
                      ),
                    ),
                  ),
            ],
          ),

          if (!isGuest)
            Positioned(
              bottom: 30,
              right: 20,
              child: FloatingActionButton.extended(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrderHistoryScreen())),
                backgroundColor: const Color(0xFF6366F1),
                icon: const Icon(Icons.moped_rounded, color: Colors.white),
                label: const Text("Track Order", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }
}

class _CanteenCard extends StatelessWidget {
  final dynamic data;
  const _CanteenCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isOpen = data['status'] == 'Open';

    return ColorFiltered(
      colorFilter: isOpen ? const ColorFilter.mode(Colors.transparent, BlendMode.multiply) : const ColorFilter.matrix([
        0.2, 0.2, 0.2, 0, 0,
        0.2, 0.2, 0.2, 0, 0,
        0.2, 0.2, 0.2, 0, 0,
        0,   0,   0,   1, 0,
      ]),
      child: Opacity(
        opacity: isOpen ? 1.0 : 0.6,
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.03)),
          boxShadow: [if (!isDark) BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 8))],
        ),
        child: InkWell(
          onTap: isOpen ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => MenuScreen(canteenId: data['id'], canteenName: data['name']))) : null,
          borderRadius: BorderRadius.circular(24),
          child: Column(
            children: [
              Container(
                height: 120,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [const Color(0xFF6366F1), const Color(0xFF8B5CF6).withOpacity(0.8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: const Icon(Icons.restaurant_rounded, color: Colors.white, size: 40),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(data['name'], style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                              if (!isOpen) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                                  child: const Text('CLOSED', style: TextStyle(color: Colors.red, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text('North Indian • Rolls • Beverages', style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    _buildRatingBadge(data['ratingCount'] != null && data['ratingCount'] > 0 
                        ? (data['ratingSum'] / data['ratingCount']).toStringAsFixed(1)
                        : null),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildRatingBadge(String? rating) {
    if (rating == null) return const SizedBox();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: Colors.green.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          const Icon(Icons.star_rounded, color: Colors.green, size: 16),
          const SizedBox(width: 4),
          Text(rating, style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w900, fontSize: 13)),
        ],
      ),
    );
  }
}

class MenuScreen extends StatefulWidget {
  final String canteenId, canteenName;
  const MenuScreen({super.key, required this.canteenId, required this.canteenName});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  bool vegOnly = false;
  String searchQuery = '';
  final ValueNotifier<String> _selectedCategory = ValueNotifier<String>('');
  final Map<String, GlobalKey> _sectionKeys = {};
  List<dynamic> _sections = [];
  bool _loading = true;
  Timer? _refreshTimer;
  final ScrollController _menuScrollController = ScrollController();
  final ScrollController _sidebarScrollController = ScrollController();
  final Map<String, GlobalKey> _sidebarKeys = {};
  bool _isManualScrolling = false;
  int _lastScrollCheck = 0;

  @override
  void initState() {
    super.initState();
    _fetchMenu();
    _refreshTimer = Timer.periodic(const Duration(seconds: 7), (_) {
      _fetchMenu(silent: true);
    });
    _menuScrollController.addListener(_onMenuScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CartProvider>().setActiveCanteen(widget.canteenName, id: widget.canteenId);
    });
  }

  void _onMenuScroll() {
    if (_isManualScrolling || _sections.isEmpty) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastScrollCheck < 100) return;
    _lastScrollCheck = now;

    String? mostVisible;
    double minTopDist = 10000;

    for (var section in _sections) {
      final title = section['title'];
      final key = _sectionKeys[title];
      if (key == null) continue;

      final context = key.currentContext;
      if (context == null) continue;

      final rb = context.findRenderObject() as RenderBox;
      final position = rb.localToGlobal(Offset.zero);

      final topDist = (position.dy - 200).abs(); 

      if (topDist < minTopDist) {
        minTopDist = topDist;
        mostVisible = title;
      }
    }

    if (mostVisible != null && mostVisible != _selectedCategory.value) {
      _selectedCategory.value = mostVisible!;
      _syncSidebarToSelectedCategory();
    }
  }

  void _syncSidebarToSelectedCategory() {
    final key = _sidebarKeys[_selectedCategory.value];
    if (key == null) return;
    final context = key.currentContext;
    if (context == null) return;
    Scrollable.ensureVisible(
      context, 
      duration: const Duration(milliseconds: 300), 
      curve: Curves.easeInOut,
      alignment: 0.5, 
    );
  }

  Future<void> _fetchMenu({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final newData = await MenuApi.fetchMenu(widget.canteenId);
      if (mounted) {
        setState(() {
          _sections = newData;
          if (_selectedCategory.value.isEmpty && _sections.isNotEmpty) {
            _selectedCategory.value = _sections.first['title'];
          }
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Fetch menu failed: $e');
      if (!silent && mounted) setState(() => _loading = false);
    }
  }

  Future<void> _silentRefresh() => _fetchMenu(silent: true);

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _selectedCategory.dispose();
    _menuScrollController.dispose();
    _sidebarScrollController.dispose();
    super.dispose();
  }

  void _scrollToSection(String title) {
    if (_selectedCategory.value == title) return;
    _selectedCategory.value = title;
    setState(() {
      _isManualScrolling = true;
    });

    final context = _sectionKeys[title]?.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context, 
        duration: const Duration(milliseconds: 500), 
        curve: Curves.easeOutCubic
      ).then((_) {

        Future.delayed(const Duration(milliseconds: 100), () {
          if (mounted) _isManualScrolling = false;
        });
      });
    } else {
       _isManualScrolling = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final auth = context.watch<AuthProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(widget.canteenName, style: const TextStyle(fontWeight: FontWeight.w900)),
        centerTitle: true,
        elevation: 0,
        actions: [
          _VegToggle(value: vegOnly, onChanged: (v) => setState(() => vegOnly = v)),
        ],
      ),
      body: Column(
        children: [
          _MenuSearchBar(onChanged: (v) => setState(() => searchQuery = v.toLowerCase())),
          Expanded(
            child: _loading 
              ? const Center(child: CircularProgressIndicator())
              : Row(
                  children: [
                    _MenuSidebar(
                      sections: _sections, 
                      selectedCategory: _selectedCategory, 
                      onTap: _scrollToSection,
                      sidebarController: _sidebarScrollController,
                      sidebarKeys: _sidebarKeys,
                    ),
                    Expanded(
                      child: CustomScrollView(
                        controller: _menuScrollController,
                        physics: const BouncingScrollPhysics(),
                        slivers: [
                          ..._sections.map((s) {
                            _sectionKeys.putIfAbsent(s['title'], () => GlobalKey());
                            return SliverToBoxAdapter(
                              child: _MenuSection(
                                key: _sectionKeys[s['title']],
                                data: s,
                                vegOnly: vegOnly,
                                searchQuery: searchQuery,
                                cart: cart,
                                isGuest: auth.status == AuthStatus.guest,
                              ),
                            );
                          }).toList(),
                          const SliverPadding(padding: EdgeInsets.only(bottom: 150)),
                        ],
                      ),
                    ),
                  ],
                ),
          ),
          if (auth.status != AuthStatus.guest && cart.totalItems > 0)
            _CheckoutBottomBar(cart: cart, canteenName: widget.canteenName, canteenId: widget.canteenId),
        ],
      ),
    );
  }
}

class _MenuSearchBar extends StatelessWidget {
  final ValueChanged<String> onChanged;
  const _MenuSearchBar({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: TextField(
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          hintText: 'Search for dishes...',
          hintStyle: TextStyle(color: theme.hintColor.withOpacity(0.5), fontWeight: FontWeight.w500),
          prefixIcon: Icon(Icons.search_rounded, color: theme.colorScheme.primary.withOpacity(0.7)),
          filled: true,
          fillColor: isDark ? const Color(0xFF1E293B) : Colors.grey.shade100,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: theme.colorScheme.primary.withOpacity(0.2), width: 1)),
        ),
      ),
    );
  }
}

class _MenuSidebar extends StatelessWidget {
  final List<dynamic> sections;
  final ValueListenable<String> selectedCategory;
  final Function(String) onTap;
  final ScrollController sidebarController;
  final Map<String, GlobalKey> sidebarKeys;
  const _MenuSidebar({required this.sections, required this.selectedCategory, required this.onTap, required this.sidebarController, required this.sidebarKeys});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      width: 95,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
        boxShadow: [if (!isDark) BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(4, 0))],
      ),
      child: ValueListenableBuilder<String>(
        valueListenable: selectedCategory,
        builder: (context, currentCategory, child) {
          return ListView.builder(
            controller: sidebarController,
            padding: const EdgeInsets.symmetric(vertical: 12),
            itemCount: sections.length,
            itemBuilder: (context, index) {
              final title = sections[index]['title'];
              final isSelected = currentCategory == title;
              sidebarKeys.putIfAbsent(title, () => GlobalKey());
              return _SidebarItem(
                key: sidebarKeys[title],
                title: title, 
                isSelected: isSelected, 
                onTap: () => onTap(title),
              );
            },
          );
        },
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _SidebarItem({super.key, required this.title, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected ? primary.withOpacity(isDark ? 0.15 : 0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            AnimatedScale(
              scale: isSelected ? 1.05 : 0.95,
              duration: const Duration(milliseconds: 300),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.3,
                  letterSpacing: 0.2,
                  fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                  color: isSelected ? primary : Colors.grey.shade500,
                ),
              ),
            ),
            if (isSelected) 
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.only(top: 6),
                height: 3,
                width: 12,
                decoration: BoxDecoration(
                  color: primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MenuSection extends StatelessWidget {
  final dynamic data;
  final bool vegOnly;
  final String searchQuery;
  final CartProvider cart;
  final bool isGuest;
  const _MenuSection({super.key, required this.data, required this.vegOnly, required this.searchQuery, required this.cart, required this.isGuest});

  @override
  Widget build(BuildContext context) {
    final items = (data['items'] as List).where((i) {
      if (vegOnly && i['isVeg'] == false) return false;
      if (searchQuery.isNotEmpty && !i['name'].toString().toLowerCase().contains(searchQuery)) return false;
      return true;
    }).toList();

    if (items.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 32, 16, 16),
          child: Row(
            children: [
              Container(
                width: 6, height: 24,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                data['title'].toString().toUpperCase(), 
                style: const TextStyle(
                  fontWeight: FontWeight.w900, 
                  letterSpacing: 1.5, 
                  fontSize: 14, 
                  color: Colors.grey
                )
              ),
            ],
          ),
        ),
        ...items.map((item) => _MenuItemTile(item: item, cart: cart, isGuest: isGuest)),
      ],
    );
  }
}

class _MenuItemTile extends StatelessWidget {
  final dynamic item;
  final CartProvider cart;
  final bool isGuest;
  const _MenuItemTile({required this.item, required this.cart, required this.isGuest});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cartItem = cart.items.firstWhere((e) => e.id == item['id'], orElse: () => CartItem(id: item['id'], name: item['name'], price: (item['price'] as num).toInt(), qty: 0));
    final isVeg = item['isVeg'] ?? true;
    final isAvailable = item['isAvailable'] ?? true;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B).withOpacity(0.5) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03)),
      ),
      child: Opacity(
        opacity: isAvailable ? 1.0 : 0.6,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _VegIndicator(isVeg: isVeg),
                    const SizedBox(height: 8),
                    Text(
                      item['name'], 
                      style: TextStyle(
                        fontWeight: FontWeight.w800, 
                        fontSize: 15, 
                        letterSpacing: -0.2,
                        color: isDark ? Colors.white : Colors.black87
                      )
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '₹${item['price']}', 
                          style: TextStyle(
                            fontWeight: FontWeight.w900, 
                            fontSize: 16, 
                            color: theme.colorScheme.primary
                          )
                        ),
                        if (item['ratingCount'] != null && item['ratingCount'] > 0) ...[
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.amber.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.star_rounded, color: Colors.amber, size: 12),
                                const SizedBox(width: 2),
                                Text(
                                  (item['ratingSum'] / item['ratingCount']).toStringAsFixed(1),
                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.amber),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (!isAvailable)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.withOpacity(0.2)),
                  ),
                  child: const Text('SOLD\nOUT', textAlign: TextAlign.center, style: TextStyle(color: Colors.red, fontWeight: FontWeight.w900, fontSize: 10, height: 1.2)),
                )
              else if (isGuest) 
                _LoginToOrderBtn()
              else 
                _QtyController(cartItem: cartItem, cart: cart),
            ],
          ),
        ),
      ),
    );
  }
}

class _VegIndicator extends StatelessWidget {
  final bool isVeg;
  const _VegIndicator({required this.isVeg});

  @override
  Widget build(BuildContext context) {
    final color = isVeg ? Colors.green : Colors.red;
    return Container(
      width: 14, height: 14,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Center(child: Icon(Icons.circle, color: color, size: 6)),
    );
  }
}

class _LoginToOrderBtn extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthScreen(fromInsideApp: true))), 
      child: const Text("LOGIN", style: TextStyle(color: Colors.orange, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1))
    );
  }
}

class _QtyController extends StatelessWidget {
  final CartItem cartItem;
  final CartProvider cart;
  const _QtyController({required this.cartItem, required this.cart});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;

    if (cartItem.qty == 0) {
      return Container(
        height: 36,
        width: 75,
        child: ElevatedButton(
          onPressed: () => cart.addItem(cartItem.id, cartItem.name, cartItem.price),
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            padding: EdgeInsets.zero,
            elevation: 2,
            shadowColor: primary.withOpacity(0.3),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text("ADD", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.5)),
        ),
      );
    }
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: primary, 
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: primary.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CountBtn(icon: Icons.remove, onTap: () => cart.removeSingle(cartItem.id)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text("${cartItem.qty}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
          ),
          _CountBtn(icon: Icons.add, onTap: () => cart.addItem(cartItem.id, cartItem.name, cartItem.price)),
        ],
      ),
    );
  }
}

class _CountBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CountBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 36, 
        width: 30,
        alignment: Alignment.center,
        child: Icon(icon, color: Colors.white, size: 16),
      ),
    );
  }
}

class _VegToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const _VegToggle({required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: value ? Colors.green.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: value ? Colors.green : Colors.grey.shade400,
            width: value ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14, height: 14,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.green, width: 2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Center(child: Icon(Icons.circle, color: Colors.green, size: value ? 8 : 0)),
            ),
            const SizedBox(width: 6),
            Text('VEG', style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12,
              color: value ? Colors.green : Colors.grey,
              letterSpacing: 0.5,
            )),
          ],
        ),
      ),
    );
  }
}

class _CheckoutBottomBar extends StatelessWidget {
  final CartProvider cart;
  final String canteenName;
  final String canteenId;
  const _CheckoutBottomBar({required this.cart, required this.canteenName, required this.canteenId});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, -5))],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1), padding: const EdgeInsets.all(16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CartScreen(canteenName: canteenName, canteenId: canteenId))),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text("${cart.totalItems} ITEMS", style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold)),
              Text("₹${cart.totalAmount}", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ]),
            const Row(children: [Text("VIEW CART", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), SizedBox(width: 8), Icon(Icons.shopping_bag_rounded, color: Colors.white)]),
          ],
        ),
      ),
    );
  }
}