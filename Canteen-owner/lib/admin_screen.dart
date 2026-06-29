import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'admin_provider.dart';
import 'theme_provider.dart';
import 'dart:async';
import 'main.dart';
import 'menu_management_screen.dart';
import 'dart:ui';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) {
        if (mounted) context.read<AdminProvider>().fetchOrders(silent: true);
      },
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: theme.colorScheme.surface,
        appBar: AppBar(
          toolbarHeight: 0,
          backgroundColor: theme.colorScheme.surface,
          elevation: 0,
          bottom: TabBar(
            indicatorColor: primaryColor,
            labelColor: primaryColor,
            unselectedLabelColor: theme.hintColor,
            labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.5),
            tabs: const [
              Tab(text: 'ACTIVE ORDERS', icon: Icon(Icons.receipt_long_rounded, size: 20)),
              Tab(text: 'MANAGE MENU', icon: Icon(Icons.restaurant_menu_rounded, size: 20)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _OrdersTab(admin: admin),
            const MenuManagementScreen(),
          ],
        ),
      ),
    );
  }
}

class _OrdersTab extends StatelessWidget {
  final AdminProvider admin;
  const _OrdersTab({required this.admin});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;

    return Stack(
      children: [

        Positioned(
          top: -50,
          left: -50,
          child: CircleAvatar(radius: 100, backgroundColor: primaryColor.withOpacity(0.05)),
        ),

        SafeArea(
          child: Column(
            children: [

              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(admin.canteen ?? 'Canteen Admin',
                                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: -0.5)),
                              Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(admin.canteenStatus == 'Open' ? 'LIVE DASHBOARD' : 'CANTEEN CLOSED', 
                                      style: TextStyle(
                                        fontSize: 10, 
                                        fontWeight: FontWeight.w800, 
                                        color: admin.canteenStatus == 'Open' ? Colors.grey : Colors.red, 
                                        letterSpacing: 1
                                      )),
                                ],
                              ),
                            ],
                          ),
                        ),
                        _AppActionButton(
                          icon: admin.canteenStatus == 'Open' ? Icons.storefront_rounded : Icons.domain_disabled_rounded,
                          color: admin.canteenStatus == 'Open' ? Colors.green : Colors.grey,
                          onTap: () async {
                            await admin.toggleCanteenStatus();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _AppActionButton(
                          icon: Icons.phone_android_rounded,
                          color: Colors.blue,
                          compact: true,
                          onTap: () => _showPhoneEditDialog(context, admin),
                        ),
                        const SizedBox(width: 8),
                        _AppActionButton(
                          icon: isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                          color: Colors.amber,
                          compact: true,
                          onTap: () {
                            context.read<ThemeProvider>().toggleTheme();
                          },
                        ),
                        const SizedBox(width: 8),
                        _AppActionButton(
                          icon: Icons.logout_rounded,
                          color: Colors.redAccent,
                          compact: true,
                          onTap: () async {
                            await admin.logout();
                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            } else {
                              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              _StatsBar(orders: admin.orders),

              _FilterBar(selected: admin.filterStatus, onSelect: admin.setFilter),

              Expanded(
                child: admin.loading
                    ? Center(child: CircularProgressIndicator(color: primaryColor))
                    : admin.error != null
                        ? _ErrorState(message: admin.error!, onRetry: admin.fetchOrders)
                        : admin.orders.isEmpty
                            ? _EmptyState(filter: admin.filterStatus)
                            : RefreshIndicator(
                                onRefresh: admin.fetchOrders,
                                color: primaryColor,
                                backgroundColor: theme.colorScheme.surface,
                                child: ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: admin.orders.length,
                                  itemBuilder: (context, index) => _AdminOrderCard(order: admin.orders[index]),
                                ),
                              ),
              ),
            ],
          ),
        ),

        Positioned(
          bottom: 30,
          right: 24,
          child: FloatingActionButton(
            onPressed: admin.fetchOrders,
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            child: const Icon(Icons.refresh_rounded),
          ),
        ),
      ],
    );
  }

  void _showPhoneEditDialog(BuildContext context, AdminProvider admin) {
    final controller = TextEditingController(text: admin.canteenPhone);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: const Text('Update Phone Number', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter your official contact number. Students and riders will use this to contact you about their orders.',
                style: TextStyle(fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 24),
            TextField(
              controller: controller,
              keyboardType: TextInputType.phone,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1),
              decoration: InputDecoration(
                labelText: 'Phone Number',
                prefixIcon: const Icon(Icons.phone_rounded),
                hintText: 'e.g. 9876543210',
                filled: true,
                fillColor: Theme.of(context).colorScheme.primary.withOpacity(0.05),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: () async {
              final phone = controller.text.trim();
              if (phone.isNotEmpty) {
                final success = await admin.updateCanteenPhone(phone);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(success ? '✅ Phone updated successfully!' : '❌ Failed to update phone'), backgroundColor: success ? Colors.green : Colors.red));
                }
              }
            },
            child: const Text('SAVE NUMBER', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}

class _AppActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;
  final bool compact;
  const _AppActionButton({required this.icon, required this.onTap, this.color, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: EdgeInsets.all(compact ? 8 : 12),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05)),
          boxShadow: [
            if (!isDark) BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))
          ],
        ),
        child: Icon(icon, size: compact ? 18 : 22, color: color ?? Theme.of(context).colorScheme.primary),
      ),
    );
  }
}

class _StatsBar extends StatelessWidget {
  final List<AdminOrder> orders;
  const _StatsBar({required this.orders});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final admin = context.watch<AdminProvider>();
    final allOrders = admin.allCanteenOrders;

    final placed = allOrders.where((o) => o.orderStatus == 'PLACED').length;
    final preparing = allOrders.where((o) => o.orderStatus == 'PREPARING').length;
    final ready = allOrders.where((o) => o.orderStatus == 'READY').length;
    final revenue = allOrders.where((o) => o.status == 'PAID' && o.orderStatus != 'CANCELLED').fold(0, (s, o) => s + o.totalAmount);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? theme.colorScheme.surfaceContainerHighest.withOpacity(0.5) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white10 : theme.dividerColor.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.03), blurRadius: 20, offset: const Offset(0, 10))
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statItem(context, 'New', '$placed', const Color(0xFF6366F1)),
          _divider(),
          _statItem(context, 'Cooking', '$preparing', Colors.orange),
          _divider(),
          _statItem(context, 'Ready', '$ready', Colors.blue),
          _divider(),
          _statItem(context, 'Revenue', '₹$revenue', Colors.green),
        ],
      ),
    );
  }

  Widget _statItem(BuildContext context, String label, String val, Color c) {
    return Column(
      children: [
        Text(val, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: c)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
      ],
    );
  }

  Widget _divider() {
    return Container(width: 1, height: 30, color: Colors.grey.withOpacity(0.1));
  }
}

class _FilterBar extends StatelessWidget {
  final String selected;
  final Function(String) onSelect;
  const _FilterBar({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final filters = ['NEW', 'PREPARING', 'READY', 'ALL', 'PICKED_UP', 'OUT_FOR_DELIVERY', 'DELIVERED', 'CANCELLED'];
    String chipLabel(String f) => switch(f) {
      'NEW' => 'New',
      'PREPARING' => 'Preparing',
      'READY' => 'Ready',
      'ALL' => 'All Orders',
      'PICKED_UP' => 'Collected',
      'OUT_FOR_DELIVERY' => 'On Way',
      'DELIVERED' => 'Done',
      'CANCELLED' => 'Cancelled',
      _ => f,
    };

    return Container(
      height: 50,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filters.length,
        itemBuilder: (context, i) {
          final f = filters[i];
          final isSelected = selected == f;
          final hasMarker = admin.hasMarker(f);

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Badge(
              isLabelVisible: hasMarker,
              backgroundColor: Colors.red,
              smallSize: 10,
              child: ChoiceChip(
                label: Text(chipLabel(f)),
                selected: isSelected,
                onSelected: (_) {
                  onSelect(f);
                  if (hasMarker) admin.clearMarkers(f);
                },
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                  color: isSelected ? Colors.white : Colors.grey,
                ),
                selectedColor: const Color(0xFF6366F1),
                backgroundColor: Colors.transparent,
                side: BorderSide(color: isSelected ? Colors.transparent : Colors.grey.withOpacity(0.2)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                showCheckmark: false,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PrepCountdownTimer extends StatefulWidget {
  final AdminOrder order;
  const _PrepCountdownTimer({required this.order});

  @override
  State<_PrepCountdownTimer> createState() => _PrepCountdownTimerState();
}

class _PrepCountdownTimerState extends State<_PrepCountdownTimer> {
  Timer? _timer;
  late int _remainingSecs;

  @override
  void initState() {
    super.initState();
    _calculateRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _calculateRemaining());
  }

  void _calculateRemaining() {
    if (!mounted) return;
    if (widget.order.prepStartedAt == null) {
      setState(() => _remainingSecs = 0);
      return;
    }
    final elapsed = DateTime.now().difference(widget.order.prepStartedAt!).inSeconds;
    final total = widget.order.estimatedPrepTime * 60;
    setState(() => _remainingSecs = total - elapsed);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_remainingSecs <= -3600) return const SizedBox(); 

    final isOverdue = _remainingSecs < 0;
    final absSecs = _remainingSecs.abs();
    final mins = absSecs ~/ 60;
    final secs = absSecs % 60;
    final timeStr = "${isOverdue ? '-' : ''}${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}";
    final color = isOverdue ? Colors.red : Colors.orange;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, size: 10, color: color),
          const SizedBox(width: 4),
          Text(
            timeStr,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: color,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminOrderCard extends StatelessWidget {
  final AdminOrder order;
  const _AdminOrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final orderStatus = order.orderStatus;
    final provider = context.watch<AdminProvider>();
    final isHighlighted = provider.recentlyChangedId == order.orderId;

    final statusColor = _getStatusColor(orderStatus);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isHighlighted ? theme.colorScheme.primary : (isDark ? Colors.white10 : theme.dividerColor.withOpacity(0.1)),
          width: isHighlighted ? 2.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isHighlighted ? theme.colorScheme.primary.withOpacity(0.2) : Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          children: [

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: statusColor.withOpacity(0.1),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   Row(
                    children: [
                      Container(width: 8, height: 8, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Text(orderStatus.replaceAll('_', ' '), style: TextStyle(color: statusColor, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1)),
                      if (orderStatus == 'PREPARING') ...[
                        const SizedBox(width: 12),
                        _PrepCountdownTimer(order: order),
                      ],
                    ],
                  ),
                  Text(_formatDateShort(order.createdAt), style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('#${order.orderId.substring(0, 8).toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: theme.colorScheme.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.vpn_key_rounded, size: 12, color: Colors.grey),
                            const SizedBox(width: 6),
                            _HandoverCode(code: order.pickupCode),
                          ],
                        ),
                      ),
                      Text('₹${order.totalAmount}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: theme.colorScheme.primary)),
                    ],
                  ),
                  const SizedBox(height: 12),

                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _custChip(context, Icons.person_rounded, order.userName ?? 'Guest'),
                        const SizedBox(width: 8),
                        _custChip(context, Icons.phone_rounded, order.userPhone ?? '', onTap: order.userPhone != null ? () => _launchCaller(order.userPhone!) : null),
                        const SizedBox(width: 8),
                        if (order.userPhone != null)
                          _custChip(context, Icons.chat_rounded, 'WA', color: const Color(0xFF25D366), onTap: () => _launchWhatsApp(order.userPhone!)),
                      ],
                    ),
                  ),

                  if (order.riderPhone != null && order.riderPhone!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _custChip(context, Icons.motorcycle_rounded, 'Rider Assigned', color: Colors.blue),
                          const SizedBox(width: 8),
                          _custChip(context, Icons.phone_rounded, order.riderPhone!, onTap: () => _launchCaller(order.riderPhone!)),
                          const SizedBox(width: 8),
                          _custChip(context, Icons.chat_rounded, 'WA', color: const Color(0xFF25D366), onTap: () => _launchWhatsApp(order.riderPhone!)),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 16),

                  ...order.items.entries.map((e) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: theme.dividerColor.withOpacity(0.05), borderRadius: BorderRadius.circular(8)),
                          child: Text('${e.value}x', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
                      ],
                    ),
                  )),

                  if (order.instructions != null && order.instructions!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
                      child: Row(
                        children: [
                          const Icon(Icons.info_rounded, color: Colors.orange, size: 16),
                          const SizedBox(width: 8),
                          Expanded(child: Text('Note: ${order.instructions}', style: const TextStyle(color: Colors.orange, fontSize: 12, fontWeight: FontWeight.bold))),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  Row(
                    children: _buildActionButtons(context, order),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _custChip(BuildContext context, IconData icon, String label, {VoidCallback? onTap, Color? color}) {
    if (label.isEmpty) return const SizedBox();
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: (color ?? Theme.of(context).dividerColor).withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, size: 12, color: color ?? Colors.grey.shade600),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color ?? Colors.grey.shade700)),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String s) => switch(s) {
    'PLACED' => const Color(0xFF6366F1),
    'PREPARING' => Colors.orange,
    'READY' => Colors.blue,
    'DELIVERED' || 'PICKED_UP' => Colors.green,
    'CANCELLED' => Colors.red,
    _ => Colors.grey
  };

  String _formatDateShort(String s) {
    try {
      final dt = DateTime.parse(s).toLocal();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final date = DateTime(dt.year, dt.month, dt.day);
      final timeStr = '${dt.hour % 12 == 0 ? 12 : dt.hour % 12}:${dt.minute.toString().padLeft(2, '0')} ${dt.hour >= 12 ? 'PM' : 'AM'}';

      if (date == today) return timeStr;
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[dt.month - 1]} ${dt.day}, $timeStr';
    } catch (_) { return ''; }
  }

  List<Widget> _buildActionButtons(BuildContext context, AdminOrder order) {
    final status = order.orderStatus;
    final buttons = <Widget>[];

    if (order.status != 'PAID') return [const Expanded(child: Center(child: Text('Payment Pending', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold))))];

    if (status == 'PLACED') {
      buttons.add(Expanded(child: _btn(context, 'ACCEPT & PREPARE', Colors.orange, () => _showPrepTimePicker(context, order))));
    } else if (status == 'PREPARING') {
      buttons.add(Expanded(child: _btn(context, 'MARK READY', Colors.blue, () => context.read<AdminProvider>().updateOrderStatus(order.orderId, 'READY'))));
    } else if (status == 'READY') {
      buttons.add(Expanded(child: _btn(context, 'PICKED UP', Colors.green, () => _showPickupVerification(context, order))));
    }

    if (!['DELIVERED', 'PICKED_UP', 'CANCELLED'].contains(status)) {
      if (buttons.isNotEmpty) buttons.add(const SizedBox(width: 8));
      buttons.add(_btn(context, 'CANX', Colors.red, () => _showCancellationWarning(context, order), icon: Icons.close_rounded));
    }

    return buttons;
  }

  Widget _btn(BuildContext context, String label, Color c, VoidCallback onTap, {IconData? icon}) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: c,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 0,
      ),
      child: icon != null ? Icon(icon, size: 20) : Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
    );
  }

  void _showPrepTimePicker(BuildContext context, AdminOrder order) {
    final manualController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Container(
        padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Estimated Prep Time', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                ...[5, 10, 15, 20, 30, 45, 60].map((t) => InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    context.read<AdminProvider>().updateOrderStatus(order.orderId, 'PREPARING', prepTime: t);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(color: const Color(0xFF6366F1).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                    child: Text('$t MIN', style: const TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.w900)),
                  ),
                )),

                InkWell(
                  onTap: () {

                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                    child: const Text('CUSTOM', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            TextField(
              controller: manualController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'Or type manually (mins)...',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.check_circle, color: Color(0xFF6366F1)),
                  onPressed: () {
                    final mins = int.tryParse(manualController.text);
                    if (mins != null) {
                      Navigator.pop(context);
                      context.read<AdminProvider>().updateOrderStatus(order.orderId, 'PREPARING', prepTime: mins);
                    }
                  },
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showCancellationWarning(BuildContext context, AdminOrder order) {
    final reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Cancel Order?', style: TextStyle(fontWeight: FontWeight.w900, color: Colors.red)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you sure you want to cancel Order #${order.orderId.substring(0, 8).toUpperCase()}?\n\nThis action cannot be undone.'),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: InputDecoration(
                labelText: 'Reason for Cancellation (Required)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('No, Keep It')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () {
              final reason = reasonController.text.trim();
              if (reason.isEmpty) return; 
              Navigator.pop(ctx);
              context.read<AdminProvider>().updateOrderStatus(order.orderId, 'CANCELLED', cancelReason: reason);
            },
            child: const Text('Yes, Cancel Order'),
          ),
        ],
      ),
    );
  }

  void _showPickupVerification(BuildContext context, AdminOrder order) {
    final controller = TextEditingController();
    String? error;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Verify Handover', style: TextStyle(fontWeight: FontWeight.w900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Ask the rider/student for their 4-digit code to confirm pickup.', 
                  style: TextStyle(fontSize: 13, color: Colors.grey)),
              const SizedBox(height: 20),
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 8),
                textAlign: TextAlign.center,
                maxLength: 4,
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'XXXX',
                  errorText: error,
                  filled: true,
                  fillColor: Colors.grey.withOpacity(0.1),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
                onChanged: (_) {
                  if (error != null) setState(() => error = null);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                final entered = controller.text.trim().toUpperCase();
                if (entered == order.pickupCode) {
                  Navigator.pop(dialogCtx);
                  final success = await context.read<AdminProvider>().updateOrderStatus(order.orderId, 'PICKED_UP');
                  if (!success && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to update status. Check backend.')));
                  }
                } else {
                  setState(() => error = 'Incorrect code');
                }
              },
              child: const Text('Verify & Complete'),
            ),
          ],
        ),
      ),
    );
  }
}

void _launchCaller(String p) async => await launchUrl(Uri.parse('tel:$p'));
void _launchWhatsApp(String p) async => await launchUrl(Uri.parse('https://wa.me/91$p'), mode: LaunchMode.externalApplication);

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(message), TextButton(onPressed: onRetry, child: const Text('Retry'))]));
}

class _EmptyState extends StatelessWidget {
  final String filter;
  const _EmptyState({required this.filter});
  @override
  Widget build(BuildContext context) => Center(child: Text('No $filter orders yet', style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)));
}

class _HandoverCode extends StatefulWidget {
  final String code;
  const _HandoverCode({required this.code});

  @override
  State<_HandoverCode> createState() => _HandoverCodeState();
}

class _HandoverCodeState extends State<_HandoverCode> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _obscured = !_obscured),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(
          _obscured ? '****' : widget.code.toUpperCase(),
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 14,
            letterSpacing: 2.0,
            color: Colors.blueGrey,
          ),
        ),
      ),
    );
  }
}