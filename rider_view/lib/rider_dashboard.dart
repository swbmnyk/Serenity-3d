import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'rider_provider.dart';
import 'local_notifications.dart';
import 'theme_provider.dart';

class RiderDashboard extends StatefulWidget {
  const RiderDashboard({super.key});

  @override
  State<RiderDashboard> createState() => _RiderDashboardState();
}

class _RiderDashboardState extends State<RiderDashboard> {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();

    _refreshTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) {
        if (mounted) context.read<RiderProvider>().fetchOrders(silent: true);
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RiderProvider>().loadLocationSettings();
      LocalNotifications.requestPermission();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final rider = context.watch<RiderProvider>();
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hey, ${rider.riderName} 👋',
                style: const TextStyle(
                    fontWeight: FontWeight.w900, fontSize: 18)),
            const Text('Delivery Dashboard',
                style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded, color: Colors.amber),
            onPressed: () {
              context.read<ThemeProvider>().toggleTheme();
            },
            tooltip: 'Toggle Theme',
          ),
          IconButton(
            icon: const Icon(Icons.phone_android_rounded, color: Colors.blue),
            onPressed: () => _showPhoneEditDialog(context, rider),
            tooltip: 'My Phone Number',
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: rider.fetchOrders,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [

          _LocationSharingBar(
            isEnabled: rider.isLocationSharingEnabled,
            onToggle: (val) => rider.toggleLocationSharing(val),
          ),

          _StatsBar(
            available: rider.activeDeliveries.where((o) => ['PLACED', 'PREPARING', 'READY'].contains(o.orderStatus)).length,
            active: rider.activeDeliveries
                .where((o) => o.orderStatus == 'OUT_FOR_DELIVERY')
                .length,
            delivered: rider.activeDeliveries
                .where((o) => o.orderStatus == 'DELIVERED')
                .length,
          ),

          Expanded(
            child: rider.loading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFF10B981)))
                : rider.error != null
                    ? _ErrorState(
                        message: rider.error!,
                        onRetry: rider.fetchOrders,
                      )
                    : _buildOrderList(rider.activeDeliveries,
                        emptyMsg: 'No deliveries available at the moment'),
          ),
        ],
      ),
    );
  }

  void _showPhoneEditDialog(BuildContext context, RiderProvider rider) {
    final controller = TextEditingController(text: rider.riderPhone);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: const Text('My Contact Number', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('This number will be shared with customers when you pick up their orders.',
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
                await rider.setRiderPhone(phone);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('✅ Phone number saved locally!'), backgroundColor: Colors.green));
                }
              }
            },
            child: const Text('SAVE NUMBER', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderList(List<DeliveryOrder> orders,
      {required String emptyMsg}) {
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.moped_rounded, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(emptyMsg,
                style: const TextStyle(color: Colors.grey, fontSize: 14)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<RiderProvider>().fetchOrders(silent: true),
      color: const Color(0xFF10B981),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        itemCount: orders.length,
        itemBuilder: (context, i) => _DeliveryOrderCard(order: orders[i]),
      ),
    );
  }
}

class _StatsBar extends StatelessWidget {
  final int available, active, delivered;
  const _StatsBar(
      {required this.available,
      required this.active,
      required this.delivered});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Row(
        children: [
          _StatChip('Available', '$available', const Color(0xFF10B981), Icons.delivery_dining_rounded),
          const SizedBox(width: 12),
          _StatChip('Active', '$active', Colors.orange, Icons.motorcycle_rounded),
          const SizedBox(width: 12),
          _StatChip('Delivered', '$delivered', const Color(0xFF6366F1), Icons.verified_rounded),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label, value;
  final Color color;
  final IconData icon;
  const _StatChip(this.label, this.value, this.color, this.icon);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(isDark ? 0.15 : 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.2), width: 1.5),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 8),
            Text(value,
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                    color: color,
                    letterSpacing: 1)),
            const SizedBox(height: 2),
            Text(label.toUpperCase(),
                style: TextStyle(
                    fontSize: 9, 
                    fontWeight: FontWeight.w800,
                    color: color.withOpacity(0.7),
                    letterSpacing: 0.5)),
          ],
        ),
      ),
    );
  }
}

class _DeliveryOrderCard extends StatelessWidget {
  final DeliveryOrder order;
  const _DeliveryOrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final os = order.orderStatus;
    final provider = context.watch<RiderProvider>();
    final isHighlighted = provider.recentlyChangedId == order.orderId;

    final statusColor = switch (os) {
      'PLACED' => isDark ? Colors.blueGrey : Colors.blueGrey.shade400,
      'PREPARING' => Colors.orange,
      'READY' => const Color(0xFF10B981),
      'OUT_FOR_DELIVERY' => Colors.orange,
      'DELIVERED' => const Color(0xFF6366F1),
      'CANCELLED' => Colors.redAccent,
      _ => Colors.grey,
    };

    final statusLabel = switch (os) {
      'PLACED' => 'PLACED',
      'PREPARING' => 'PREPARING',
      'READY' => 'READY FOR PICKUP',
      'OUT_FOR_DELIVERY' => 'ON THE WAY',
      'DELIVERED' => 'DELIVERED ✓',
      'CANCELLED' => 'CANCELLED',
      _ => os,
    };

    return _PulseHighlight(
      isHighlighted: isHighlighted,
      child: Card(
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
              color: isHighlighted
                  ? theme.colorScheme.primary
                  : (isDark ? Colors.white10 : theme.dividerColor.withOpacity(0.1)),
              width: isHighlighted ? 2.5 : 1.2),
        ),
        color: theme.colorScheme.surface,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '#${order.orderId.substring(0, 8).toUpperCase()}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            letterSpacing: 1),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.storefront_rounded, size: 12, color: theme.colorScheme.primary.withOpacity(0.6)),
                          const SizedBox(width: 4),
                          Text(order.canteen.toUpperCase(),
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: theme.colorScheme.primary.withOpacity(0.8),
                                  letterSpacing: 0.5)),
                          if (order.canteenPhone != null && order.canteenPhone!.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            _SmallCircleActionBtn(
                              icon: Icons.phone_rounded,
                              color: Colors.blue,
                              onTap: () => _launchCaller(order.canteenPhone!),
                            ),
                            const SizedBox(width: 4),
                            _SmallCircleActionBtn(
                              icon: Icons.chat_bubble_rounded,
                              color: const Color(0xFF25D366),
                              onTap: () => _launchWhatsApp(order.canteenPhone!),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: statusColor.withOpacity(0.2)),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w900,
                          fontSize: 10,
                          letterSpacing: 0.5),
                    ),
                  ),
                ],
              ),

              if (os == 'PREPARING') ...[
                const SizedBox(height: 16),
                _PrepCountdownTimer(order: order),
              ],

              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),

              if (order.userName != null || order.userPhone != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withOpacity(0.03) : theme.colorScheme.primary.withOpacity(0.03),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : theme.colorScheme.primary.withOpacity(0.05)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.person_rounded, size: 18, color: theme.colorScheme.primary),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.userName ?? 'Guest Customer',
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                            ),
                            if (order.userPhone != null && order.userPhone!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  order.userPhone!,
                                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.bold),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (order.userPhone != null && order.userPhone!.isNotEmpty) ...[
                        _CircleActionBtn(
                          icon: Icons.phone_forwarded_rounded,
                          color: Colors.green,
                          onTap: () => _launchCaller(order.userPhone!),
                        ),
                        const SizedBox(width: 10),
                        _CircleActionBtn(
                          icon: Icons.chat_bubble_rounded,
                          color: const Color(0xFF25D366),
                          onTap: () => _launchWhatsApp(order.userPhone!),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _infoRow(context, Icons.location_on_rounded, order.deliveryLocation ?? 'Takeaway', Colors.blue),
                        if (order.instructions != null && order.instructions!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          _infoRow(context, Icons.notes_rounded, order.instructions!, Colors.orange),
                        ],
                        const SizedBox(height: 8),
                         _infoRow(context, Icons.access_time_rounded, _formatDate(order.createdAt), Colors.grey),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _ActionArea(order: order),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(BuildContext context, IconData icon, String text, Color color) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color.withOpacity(0.7)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  void _launchCaller(String phone) async {
    final Uri url = Uri.parse('tel:$phone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  void _launchWhatsApp(String phone) async {
    var cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanPhone.length == 10) cleanPhone = '91$cleanPhone';
    final Uri url = Uri.parse('whatsapp://send?phone=$cleanPhone');
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      final Uri webUrl = Uri.parse('https://wa.me/$cleanPhone');
      launchUrl(webUrl, mode: LaunchMode.externalApplication);
    }
  }

  String _formatDate(String dateStr) {
    try {
      if (dateStr.isEmpty) return '';
      final dt = DateTime.parse(dateStr).toLocal();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final date = DateTime(dt.year, dt.month, dt.day);
      final timeStr = '${dt.hour % 12 == 0 ? 12 : dt.hour % 12}:${dt.minute.toString().padLeft(2, '0')} ${dt.hour >= 12 ? 'PM' : 'AM'}';

      if (date == today) return timeStr;
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[dt.month - 1]} ${dt.day}, $timeStr';
    } catch (_) {
      return '';
    }
  }
}

class _SmallCircleActionBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _SmallCircleActionBtn({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.08),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(6.0),
          child: Icon(icon, size: 12, color: color),
        ),
      ),
    );
  }
}

class _CircleActionBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _CircleActionBtn({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.12),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}

class _ActionArea extends StatelessWidget {
  final DeliveryOrder order;
  const _ActionArea({required this.order});

  @override
  Widget build(BuildContext context) {
    final os = order.orderStatus;

    if (os == 'PLACED' || os == 'PREPARING') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          os == 'PLACED' ? '⏳ Wait' : '🍳 Cooking',
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.grey),
        ),
      );
    }

    if (os == 'READY') {
      return _ActionBtn(
        label: 'Pickup',
        icon: Icons.qr_code_rounded,
        color: const Color(0xFF10B981),
        onTap: () => _showPickupCode(context, order),
      );
    }

    if (os == 'PICKED_UP') {
      return _ActionBtn(
        label: 'Start Delivery',
        icon: Icons.motorcycle_rounded,
        color: Colors.orange,
        onTap: () => context.read<RiderProvider>().updateOrderStatus(order.orderId, 'OUT_FOR_DELIVERY'),
      );
    }

    if (os == 'OUT_FOR_DELIVERY') {
      return _ActionBtn(
        label: 'Deliver',
        icon: Icons.check_circle_rounded,
        color: const Color(0xFF6366F1),
        onTap: () => _showCodeVerification(
          context,
          order,
          'DELIVERED',
          'delivery',
          'Confirm Delivery',
          'Ask the customer for their delivery code.',
          'e.g. 2EFC',
        ),
      );
    }

    if (os == 'DELIVERED') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF6366F1).withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.done_all_rounded, size: 14, color: Color(0xFF6366F1)),
            SizedBox(width: 4),
            Text('Done', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFF6366F1))),
          ],
        ),
      );
    }

    return const SizedBox();
  }

  void _showPickupCode(BuildContext context, DeliveryOrder order) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Your Pickup Code', style: TextStyle(fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Tell this code to the canteen owner.', style: TextStyle(fontSize: 13, color: Colors.grey), textAlign: TextAlign.center),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3)),
              ),
              child: Text(
                order.pickupCode,
                style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w900, letterSpacing: 8, color: Color(0xFF10B981)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }

  void _showCodeVerification(
    BuildContext context,
    DeliveryOrder order,
    String newStatus,
    String action,
    String title,
    String subtitle,
    String hintText,
  ) {
    final controller = TextEditingController();
    String? errorText;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(subtitle, style: const TextStyle(fontSize: 13, color: Colors.grey)),
              const SizedBox(height: 20),
              TextField(
                controller: controller,
                textCapitalization: TextCapitalization.characters,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 8),
                decoration: InputDecoration(
                  hintText: 'XXXX',
                  errorText: errorText,
                  filled: true,
                  fillColor: Colors.grey.withOpacity(0.1),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () async {
                final entered = controller.text.trim().toUpperCase();
                final rider = dialogContext.read<RiderProvider>();
                if (rider.verifyCode(order.orderId, entered, action)) {
                  Navigator.pop(dialogContext);
                  final success = await rider.updateOrderStatus(order.orderId, newStatus);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success ? '✅ Success!' : '❌ Failed'), backgroundColor: success ? Colors.green : Colors.red));
                  }
                } else {
                  setDialogState(() => errorText = 'Incorrect code');
                }
              },
              child: const Text('Confirm'),
            ),
          ],
        ),
      ),
    );
  }

  void _launchWhatsApp(String phone) async {
    var cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanPhone.length == 10) cleanPhone = '91$cleanPhone';
    final Uri url = Uri.parse('whatsapp://send?phone=$cleanPhone');
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      final Uri webUrl = Uri.parse('https://wa.me/$cleanPhone');
      launchUrl(webUrl, mode: LaunchMode.externalApplication);
    }
  }
}

class _PrepCountdownTimer extends StatefulWidget {
  final DeliveryOrder order;
  const _PrepCountdownTimer({required this.order});

  @override
  State<_PrepCountdownTimer> createState() => _PrepCountdownTimerState();
}

class _PrepCountdownTimerState extends State<_PrepCountdownTimer> {
  Timer? _timer;
  String _timeStr = '';

  @override
  void initState() {
    super.initState();
    _updateTime();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _updateTime());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _updateTime() {
    final et = widget.order.estimatedPrepTime;
    final sa = widget.order.prepStartedAt;
    if (et <= 0 || sa == null) return;

    final now = DateTime.now();
    final diff = now.difference(sa);
    final remaining = (et * 60) - diff.inSeconds;

    if (!mounted) return;
    setState(() {
      if (remaining > 0) {
        final m = (remaining / 60).floor();
        final s = remaining % 60;
        _timeStr = 'Ready in ${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
      } else {
        _timeStr = 'Hurry up! Almost ready';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_timeStr.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, size: 14, color: Colors.orange),
          const SizedBox(width: 8),
          Text(
            _timeStr,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: Colors.orange,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseHighlight extends StatefulWidget {
  final Widget child;
  final bool isHighlighted;

  const _PulseHighlight({required this.child, required this.isHighlighted});

  @override
  State<_PulseHighlight> createState() => _PulseHighlightState();
}

class _PulseHighlightState extends State<_PulseHighlight> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    if (widget.isHighlighted) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_PulseHighlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isHighlighted && !oldWidget.isHighlighted) {
      _controller.repeat(reverse: true);
    } else if (!widget.isHighlighted && oldWidget.isHighlighted) {
      _controller.stop();
      _controller.animateBack(0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              if (widget.isHighlighted)
                BoxShadow(
                  color: const Color(0xFF6366F1).withOpacity(0.3 * _controller.value),
                  blurRadius: 10 * _controller.value,
                  spreadRadius: 2 * _controller.value,
                ),
            ],
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _ActionBtn({required this.label, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 16),
        label: Text(label.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Try Again')),
          ],
        ),
      ),
    );
  }
}

class _LocationSharingBar extends StatelessWidget {
  final bool isEnabled;
  final ValueChanged<bool> onToggle;

  const _LocationSharingBar({required this.isEnabled, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = isEnabled ? Colors.green : Colors.grey;

    return Container(
      width: double.infinity,
      color: isEnabled ? Colors.green.withOpacity(0.05) : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isEnabled ? Colors.green.withOpacity(0.12) : Colors.grey.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isEnabled ? Icons.sensors_rounded : Icons.sensors_off_rounded,
              size: 20,
              color: color,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      isEnabled ? 'Location Sharing Live' : 'Location Sharing Off',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: isEnabled ? (isDark ? Colors.green.shade300 : Colors.green.shade700) : Colors.grey,
                      ),
                    ),
                    if (isEnabled) ...[
                      const SizedBox(width: 8),
                      _PulseIndicator(),
                    ],
                  ],
                ),
                Text(
                  isEnabled 
                    ? 'Customers can see your live position' 
                    : 'Turn on to let customers track delivery',
                  style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: isEnabled,
            onChanged: onToggle,
            activeColor: Colors.green,
            activeTrackColor: Colors.green.withOpacity(0.3),
          ),
        ],
      ),
    );
  }
}

class _PulseIndicator extends StatefulWidget {
  @override
  State<_PulseIndicator> createState() => _PulseIndicatorState();
}

class _PulseIndicatorState extends State<_PulseIndicator> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _controller.drive(CurveTween(curve: Curves.easeInOut)),
      child: Container(
        width: 8, height: 8,
        decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
      ),
    );
  }
}
