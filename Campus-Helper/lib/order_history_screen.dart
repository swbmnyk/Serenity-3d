import './utils/api_client.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_provider.dart';
import 'local_notifications.dart';

class OrderHistoryScreen extends StatefulWidget {
  final String? highlightOrderId;
  const OrderHistoryScreen({super.key, this.highlightOrderId});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  static const String BACKEND_BASE =
      'https://campus-helper-backend-betaedition.onrender.com';

  List<dynamic> _orders = [];
  bool _initialLoading = true;
  Timer? _refreshTimer;
  String? _recentlyChangedId;

  @override
  void initState() {
    super.initState();
    _fetchOrders();

    _refreshTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _fetchOrders(),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchOrders() async {
    try {
      final auth = context.read<AuthProvider>();
      final userId = auth.userId;

      final uri = userId.isNotEmpty
          ? Uri.parse('$BACKEND_BASE/orders?userId=$userId')
          : Uri.parse('$BACKEND_BASE/orders');

      final resp = await ApiClient.get(uri);
      if (resp.statusCode == 200 && mounted) {
        setState(() {
          final List<dynamic> fetched = jsonDecode(resp.body);
          var active = fetched.where((o) => o['status'] != 'PENDING_PAYMENT' && o['status'] != 'PENDING').toList();
          active.sort((a, b) {
            final dateStrA = a['createdAt'] is Map ? a['createdAt']['\$date'] : a['createdAt'];
            final dateStrB = b['createdAt'] is Map ? b['createdAt']['\$date'] : b['createdAt'];

            final dateA = DateTime.tryParse(dateStrA?.toString() ?? '') ?? DateTime(2000);
            final dateB = DateTime.tryParse(dateStrB?.toString() ?? '') ?? DateTime(2000);
            return dateB.compareTo(dateA);
          });

          if (!_initialLoading) {
            for (var newO in active) {
              var oldO = _orders.firstWhere((o) => o['orderId'] == newO['orderId'], orElse: () => null);
              if (oldO != null && oldO['orderStatus'] != newO['orderStatus']) {

                final bool isEarlyUpdate = (oldO['orderStatus'] == 'PLACED' && newO['orderStatus'] == 'PREPARING');

                if (!isEarlyUpdate) {
                  FlutterRingtonePlayer().playNotification();

                  LocalNotifications.showNotification(
                    id: newO['orderId'].hashCode,
                    title: 'Order Status Updated',
                    body: 'Your order at ${newO['canteen'] ?? 'the canteen'} is now ${newO['orderStatus']}',
                  );

                  _recentlyChangedId = newO['orderId'];
                  Future.delayed(const Duration(seconds: 4), () {
                    if (mounted) {
                      setState(() => _recentlyChangedId = null);
                    }
                  });
                }
                break; 
              }
            }
          }

          _orders = active;
          _initialLoading = false;
        });
      }
    } catch (_) {
      if (mounted && _initialLoading) {
        setState(() => _initialLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Your Orders'), centerTitle: true),
      body: _initialLoading
          ? const Center(child: CircularProgressIndicator())
          : _orders.isEmpty
              ? _buildEmptyState(theme)
              : RefreshIndicator(
                  onRefresh: _fetchOrders,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: _orders.length,
                    itemBuilder: (context, index) {
                      final orderIdStr = _orders[index]['orderId'];
                      final isSystemHighlighted = _recentlyChangedId != null && _recentlyChangedId == orderIdStr;
                      final isSearchHighlighted = widget.highlightOrderId != null && widget.highlightOrderId == orderIdStr;
                      final isHighlighted = isSystemHighlighted || isSearchHighlighted;
                      return _OrderCard(order: _orders[index], isHighlighted: isHighlighted);
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_rounded,
              size: 64, color: theme.hintColor.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text('No orders yet', style: TextStyle(color: theme.hintColor)),
        ],
      ),
    );
  }
}

class _OrderCard extends StatefulWidget {
  final dynamic order;
  final bool isHighlighted;
  const _OrderCard({required this.order, this.isHighlighted = false});

  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard> {
  static const String BACKEND_BASE =
      'https://campus-helper-backend-betaedition.onrender.com';
  final Set<String> _locallyRated = {};

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final paymentStatus = order['status'] ?? 'PENDING';
    final orderStatus = order['orderStatus'] ?? 'PLACED';
    final isPaid = paymentStatus == 'PAID';
    final isCancelled = orderStatus == 'CANCELLED';
    final orderType = order['orderType'] ?? 'Takeaway';
    final rawOrderId = (order['orderId'] ?? '').toString();
    final isDelivery = orderType == 'Delivery';
    final isOrderReceived = isDelivery
        ? orderStatus == 'DELIVERED'
        : orderStatus == 'PICKED_UP';

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: widget.isHighlighted ? const Color(0xFF6366F1) : theme.dividerColor.withOpacity(0.1),
          width: widget.isHighlighted ? 2.5 : 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  order['canteen'] ?? 'Unknown Canteen',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isCancelled
                        ? Colors.red.withOpacity(0.1)
                        : isPaid
                            ? Colors.green.withOpacity(0.1)
                            : Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Builder(builder: (context) {
                    final prepTime = order['estimatedPrepTime'] as int? ?? 0;
                    final sa = order['prepStartedAt'];
                    DateTime? prepStartedAt;
                    if (orderStatus == 'PREPARING' && prepTime > 0 && sa != null) {
                      prepStartedAt = sa is String ? DateTime.parse(sa).toLocal() : (sa is Map ? DateTime.parse(sa['\$date']).toLocal() : null);
                    }

                    return _StatusWithTimer(
                      baseStatus: isCancelled ? 'CANCELLED' : (orderStatus == 'PLACED' ? paymentStatus : orderStatus),
                      prepStartedAt: prepStartedAt,
                      estimatedPrepTime: prepTime,
                      style: TextStyle(
                        color: isCancelled
                            ? Colors.red
                            : isPaid
                                ? Colors.green
                                : Colors.orange,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    );
                  }),
                ),
              ],
            ),

            if (rawOrderId.isNotEmpty) ...[
              const SizedBox(height: 10),
              Builder(builder: (context) {

                final isDelivery = orderType == 'Delivery';
                final String? serverPickupCode = order['pickupCode'];
                final String? serverDeliveryCode = order['deliveryCode'];

                String code;
                if (isDelivery) {
                  code = serverDeliveryCode ?? (rawOrderId.length >= 4 
                      ? rawOrderId.substring(rawOrderId.length - 4).toUpperCase() 
                      : rawOrderId.toUpperCase());
                } else {
                  code = serverPickupCode ?? (rawOrderId.length >= 4 
                      ? rawOrderId.substring(0, 4).toUpperCase() 
                      : rawOrderId.toUpperCase());
                }
                final label = 'Handover Code';
                final labelColor = isDelivery
                    ? Colors.teal
                    : const Color(0xFF6366F1);

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: labelColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: labelColor.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isDelivery
                            ? Icons.lock_rounded
                            : Icons.qr_code_rounded,
                        size: 18,
                        color: labelColor,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$label: ',
                        style: TextStyle(
                          fontSize: 13,
                          color: labelColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        code,
                        style: TextStyle(
                          fontSize: 20,
                          color: labelColor,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],

            if (isPaid && !isCancelled && !isOrderReceived) ...[
              const SizedBox(height: 12),
              Column(
                children: [

                  if (order['canteenPhone'] != null && order['canteenPhone'].toString().isNotEmpty)
                    _ContactChip(
                      label: 'Canteen Assistance',
                      phone: order['canteenPhone'],
                      icon: Icons.storefront_rounded,
                      color: Colors.blue,
                    ),

                  if (orderStatus == 'OUT_FOR_DELIVERY' && order['riderPhone'] != null && order['riderPhone'].toString().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _ContactChip(
                      label: 'Delivery Partner',
                      phone: order['riderPhone'],
                      icon: Icons.motorcycle_rounded,
                      color: Colors.orange,
                    ),
                  ],
                ],
              ),
            ],

            const Divider(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.shopping_bag_outlined,
                        size: 14, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      orderType,
                      style:
                          const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
                Text(
                  _formatDate(order['createdAt']),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),

            const SizedBox(height: 12),

            ..._buildItemsList(order['items'], isOrderReceived: isOrderReceived, order: order),

            const Divider(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total', style: theme.textTheme.bodySmall),
                Text(
                  '₹${order['totalAmount']}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),

            if (isCancelled) ...[
              const Divider(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: (order['isRefunded'] == true ? Colors.green : Colors.red).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: (order['isRefunded'] == true ? Colors.green : Colors.red).withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Icon(
                      order['isRefunded'] == true ? Icons.check_circle_rounded : Icons.cancel_rounded,
                      color: order['isRefunded'] == true ? Colors.green : Colors.red,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order['isRefunded'] == true ? 'Order Refunded' : 'Order Cancelled',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: order['isRefunded'] == true ? Colors.green : Colors.red,
                            ),
                          ),
                          const SizedBox(height: 2),
                          if (order['cancellationReason'] != null && order['cancellationReason'].toString().isNotEmpty)
                            Text(
                              'Reason: ${order['cancellationReason']}',
                              style: TextStyle(
                                fontSize: 12,
                                color: order['isRefunded'] == true ? Colors.green : Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          const SizedBox(height: 2),
                          Text(
                            order['isRefunded'] == true
                                ? 'The refund has been successfully processed to your original payment method.'
                                : 'Your money will be refunded within 24 hours.',
                            style: TextStyle(
                              fontSize: 12,
                              color: order['isRefunded'] == true ? Colors.green : Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ]

            else if (isPaid) ...[
              const Divider(height: 24),
              _OrderStatusStepper(
                orderStatus: orderStatus,
                orderType: orderType,
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _buildItemsList(dynamic rawItems, {required bool isOrderReceived, required dynamic order}) {
    if (rawItems == null) {
      return [
        const Text('No items',
            style: TextStyle(fontSize: 13, color: Colors.grey))
      ];
    }

    final items = Map<String, dynamic>.from(rawItems as Map);

    if (items.isEmpty) {
      return [
        const Text('No items',
            style: TextStyle(fontSize: 13, color: Colors.grey))
      ];
    }

    final ratedItems = List<String>.from(order['ratedItems'] ?? []);

    return items.entries
        .where((e) => (e.value as num? ?? 0) > 0)
        .map((e) {
      final qty = (e.value as num).toInt();
      final itemName = e.key;
      final isRated = ratedItems.contains(itemName) || _locallyRated.contains(itemName);

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(itemName, style: const TextStyle(fontSize: 14))),
            if (isOrderReceived && !isRated)
              GestureDetector(
                onTap: () => _showRatingDialog(itemName, order['orderId']),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.amber.withOpacity(0.3)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star_rounded, size: 14, color: Colors.amber),
                      SizedBox(width: 2),
                      Text('Rate', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.amber)),
                    ],
                  ),
                ),
              )
            else if (isOrderReceived && isRated)
              const Icon(Icons.star_rounded, size: 16, color: Colors.amber),
            const SizedBox(width: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'x$qty',
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  void _showRatingDialog(String itemName, String orderId) {
    int selectedScore = 0;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Rate "$itemName"', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          content: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) {
                return IconButton(
                  onPressed: () => setDialogState(() => selectedScore = i + 1),
                  icon: Icon(
                    i < selectedScore ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: Colors.amber,
                    size: 32,
                  ),
                );
              }),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: selectedScore == 0 ? null : () async {
                Navigator.pop(ctx);
                try {
                  final resp = await ApiClient.post(
                    Uri.parse('$BACKEND_BASE/orders/$orderId/rate'),
                    headers: {'Content-Type': 'application/json'},
                    body: jsonEncode({'itemName': itemName, 'score': selectedScore}),
                  );
                  if (resp.statusCode == 200 && mounted) {
                    setState(() => _locallyRated.add(itemName));
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      SnackBar(content: Text('Thanks for rating $itemName!'), backgroundColor: Colors.green),
                    );
                  }
                } catch (_) {}
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(dynamic createdAt) {
    try {
      String? dateStr;
      if (createdAt is String) {
        dateStr = createdAt;
      } else if (createdAt is Map) {
        dateStr = createdAt['\$date'] as String?;
      }
      if (dateStr == null) return '';
      final dt = DateTime.parse(dateStr).toLocal();
      return '${dt.day}/${dt.month}/${dt.year}  '
          '${dt.hour.toString().padLeft(2, '0')}:'
          '${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }
}

class _OrderStatusStepper extends StatelessWidget {
  final String orderStatus;
  final String orderType;

  const _OrderStatusStepper({
    required this.orderStatus,
    required this.orderType,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final List<_StepInfo> steps;
    if (orderType == 'Delivery') {
      steps = [
        _StepInfo('Placed', Icons.receipt_long_rounded),
        _StepInfo('Preparing', Icons.soup_kitchen_rounded),
        _StepInfo('Ready', Icons.check_circle_outline_rounded),
        _StepInfo('On way', Icons.moped_rounded),
        _StepInfo('Delivered', Icons.home_rounded),
      ];
    } else {
      steps = [
        _StepInfo('Placed', Icons.receipt_long_rounded),
        _StepInfo('Preparing', Icons.soup_kitchen_rounded),
        _StepInfo('Ready', Icons.check_circle_outline_rounded),
        _StepInfo('Picked Up', Icons.shopping_bag_rounded),
      ];
    }

    final int activeIndex = _getActiveIndex(orderStatus, orderType);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Order Status',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 14),
        Row(
          children: List.generate(steps.length * 2 - 1, (i) {

            if (i.isOdd) {
              final stepBefore = i ~/ 2;
              final lineCompleted = stepBefore < activeIndex;
              return Expanded(
                child: Container(
                  height: 2,
                  color: lineCompleted
                      ? const Color(0xFF6366F1)
                      : isDark
                          ? Colors.grey.shade700
                          : Colors.grey.shade300,
                ),
              );
            }

            final stepIndex = i ~/ 2;
            final isCompleted = stepIndex <= activeIndex;
            final isCurrent = stepIndex == activeIndex;

            final color = isCompleted
                ? const Color(0xFF6366F1)
                : isDark
                    ? Colors.grey.shade700
                    : Colors.grey.shade300;

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: isCurrent ? 32 : 26,
                  height: isCurrent ? 32 : 26,
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? const Color(0xFF6366F1).withOpacity(0.15)
                        : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: color,
                      width: isCurrent ? 2.5 : 1.5,
                    ),
                  ),
                  child: Icon(
                    steps[stepIndex].icon,
                    size: isCurrent ? 15 : 12,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  steps[stepIndex].label,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight:
                        isCurrent ? FontWeight.bold : FontWeight.normal,
                    color: isCompleted
                        ? (isDark ? Colors.white : Colors.black87)
                        : Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            );
          }),
        ),
      ],
    );
  }

  int _getActiveIndex(String status, String type) {
    if (type == 'Delivery') {
      return switch (status) {
        'PLACED' => 0,
        'PREPARING' => 1,
        'READY' => 2,
        'PICKED_UP' => 3,
        'OUT_FOR_DELIVERY' => 3,
        'DELIVERED' => 4,
        _ => 0,
      };
    } else {
      return switch (status) {
        'PLACED' => 0,
        'PREPARING' => 1,
        'READY' => 2,
        'PICKED_UP' => 3,
        _ => 0,
      };
    }
  }
}

class _StepInfo {
  final String label;
  final IconData icon;
  _StepInfo(this.label, this.icon);
}

class _StatusWithTimer extends StatefulWidget {
  final String baseStatus;
  final DateTime? prepStartedAt;
  final int estimatedPrepTime;
  final TextStyle style;

  const _StatusWithTimer({
    required this.baseStatus,
    this.prepStartedAt,
    this.estimatedPrepTime = 0,
    required this.style,
  });

  @override
  State<_StatusWithTimer> createState() => _StatusWithTimerState();
}

class _StatusWithTimerState extends State<_StatusWithTimer> {
  Timer? _ticker;
  String _timerPart = '';

  @override
  void initState() {
    super.initState();
    _updateTimer();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _updateTimer());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _updateTimer() {
    if (widget.prepStartedAt == null || widget.estimatedPrepTime <= 0) {
      if (_timerPart.isNotEmpty) setState(() => _timerPart = '');
      return;
    }

    final now = DateTime.now();
    final diff = now.difference(widget.prepStartedAt!);
    final remaining = (widget.estimatedPrepTime * 60) - diff.inSeconds;

    String newPart = '';
    if (remaining > 0) {
      final m = (remaining / 60).floor();
      final s = remaining % 60;
      newPart = ' (${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')})';
    } else {
      newPart = ' (Almost ready)';
    }

    if (newPart != _timerPart && mounted) {
      setState(() => _timerPart = newPart);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      '${widget.baseStatus}$_timerPart',
      style: widget.style,
    );
  }
}
class _ContactChip extends StatelessWidget {
  final String label;
  final String phone;
  final IconData icon;
  final Color color;
  final Widget? extra;

  const _ContactChip({
    required this.label,
    required this.phone,
    required this.icon,
    required this.color,
    this.extra,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.12)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
                child: Icon(icon, size: 16, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
                    Text(phone, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                  ],
                ),
              ),
              _CircleActionBtn(
                icon: Icons.phone_rounded,
                color: Colors.green,
                onTap: () => _launchCaller(phone),
              ),
              const SizedBox(width: 8),
              _CircleActionBtn(
                icon: Icons.chat_bubble_rounded,
                color: const Color(0xFF25D366),
                onTap: () => _launchWhatsApp(phone),
              ),
            ],
          ),
        ),
        if (extra != null) ...[
          const SizedBox(height: 8),
          extra!,
        ],
      ],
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
          padding: const EdgeInsets.all(8.0),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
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
    await launchUrl(webUrl, mode: LaunchMode.externalApplication);
  }
}
