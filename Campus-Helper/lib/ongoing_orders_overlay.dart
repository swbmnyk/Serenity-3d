import './utils/api_client.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'auth_provider.dart';
import 'order_history_screen.dart';
import 'local_notifications.dart';

class OngoingOrdersOverlay extends StatefulWidget {
  const OngoingOrdersOverlay({super.key});

  @override
  State<OngoingOrdersOverlay> createState() => _OngoingOrdersOverlayState();
}

class _OngoingOrdersOverlayState extends State<OngoingOrdersOverlay> with SingleTickerProviderStateMixin {
  static const String BACKEND_BASE = 'https://campus-helper-backend-betaedition.onrender.com';

  List<dynamic> _ongoingOrders = [];
  List<dynamic> _previousAllOrders = [];
  Timer? _refreshTimer;

  Offset? _position; 

  late AnimationController _pulseController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat(reverse: true);
    _glowAnimation = Tween<double>(begin: 4.0, end: 15.0).animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));

    _fetchOrders();
    _refreshTimer = Timer.periodic(const Duration(seconds: 2), (_) => _fetchOrders());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _fetchOrders() async {
    try {
      final auth = context.read<AuthProvider>();
      if (auth.status == AuthStatus.guest || auth.userId.isEmpty) return;

      final uri = Uri.parse('$BACKEND_BASE/orders?userId=${auth.userId}');
      final resp = await ApiClient.get(uri);

      if (resp.statusCode == 200 && mounted) {
        final List<dynamic> allOrders = jsonDecode(resp.body);

        final active = allOrders.where((o) {
          final status = o['orderStatus'];
          final payStatus = o['status'];
          return status != 'DELIVERED' && 
                 status != 'PICKED_UP' && 
                 status != 'CANCELLED' && 
                 payStatus != 'PENDING_PAYMENT' && 
                 payStatus != 'PENDING';
        }).toList();

        active.sort((a, b) {
          final dateStrA = a['createdAt'] is Map ? a['createdAt']['\$date'] : a['createdAt'];
          final dateStrB = b['createdAt'] is Map ? b['createdAt']['\$date'] : b['createdAt'];
          final dateA = DateTime.tryParse(dateStrA?.toString() ?? '') ?? DateTime(2000);
          final dateB = DateTime.tryParse(dateStrB?.toString() ?? '') ?? DateTime(2000);
          return dateB.compareTo(dateA);
        });

        if (_previousAllOrders.isNotEmpty) {
          for (var newOrder in allOrders) {
            final oldOrder = _previousAllOrders.firstWhere(
              (o) => o['orderId'] == newOrder['orderId'], 
              orElse: () => null
            );

            if (oldOrder != null && oldOrder['orderStatus'] != newOrder['orderStatus']) {
              final statusText = newOrder['orderStatus'];
              String friendlyStatus = statusText;

              switch (statusText) {
                case 'PREPARING': friendlyStatus = 'being prepared 🍳'; break;
                case 'READY': friendlyStatus = newOrder['orderType'] == 'Delivery' ? 'waiting for rider' : 'ready for pickup 🛍️'; break;
                case 'OUT_FOR_DELIVERY': friendlyStatus = 'on the way 🛵'; break;
                case 'DELIVERED': friendlyStatus = 'delivered 🎉'; break;
                case 'PICKED_UP': friendlyStatus = 'picked up 🎉'; break;
                case 'CANCELLED': friendlyStatus = 'cancelled ❌'; break;
              }

              LocalNotifications.showNotification(
                id: newOrder['orderId'].hashCode,
                title: '${newOrder['canteen']} Update',
                body: 'Order #${newOrder['orderId'].substring(0, 4).toUpperCase()} is now $friendlyStatus!',
              );
            }
          }
        }

        setState(() {
          _ongoingOrders = active;
          _previousAllOrders = allOrders;
        });
      }
    } catch (_) {

    }
  }

  @override
  Widget build(BuildContext context) {
    if (_ongoingOrders.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenSize = MediaQuery.of(context).size;

    _position ??= Offset(16, screenSize.height - 180);

    return Positioned(
      left: _position!.dx,
      top: _position!.dy,
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            _position = _position! + details.delta;

            _position = Offset(
              _position!.dx.clamp(0, 32.0), 
              _position!.dy.clamp(0, screenSize.height - 150),
            );
          });
        },
        child: Material(
          type: MaterialType.transparency,
          child: AnimatedBuilder(
            animation: _glowAnimation,
            builder: (context, child) {
              return Container(
                width: screenSize.width - 32,
                height: 90,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6366F1).withOpacity(0.3),
                      blurRadius: _glowAnimation.value,
                      spreadRadius: _glowAnimation.value / 4,
                      offset: const Offset(0, 4),
                    ),
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    )
                  ],
                  border: Border.all(
                    color: const Color(0xFF6366F1).withOpacity(0.3 + (_glowAnimation.value / 30)),
                    width: 1.5,
                  ),
                ),
                child: child,
              );
            },
            child: PageView.builder(
              itemCount: _ongoingOrders.length,
              itemBuilder: (context, index) {
                final order = _ongoingOrders[index];
                final status = order['orderStatus'] as String;
                final orderType = order['orderType'] as String;

                String displayStatus = status;
                Color statusColor = Colors.orange;
                IconData typeIcon = Icons.shopping_bag_rounded;

                if (orderType == 'Delivery') {
                  typeIcon = Icons.moped_rounded;
                } else if (orderType == 'Dine-in') {
                  typeIcon = Icons.restaurant_rounded;
                }

                final prepTime = order['estimatedPrepTime'] as int? ?? 0;
                final sa = order['prepStartedAt'];
                DateTime? prepStartedAt;
                if (status == 'PREPARING' && prepTime > 0 && sa != null) {
                  prepStartedAt = sa is String ? DateTime.parse(sa).toLocal() : (sa is Map ? DateTime.parse(sa['\$date']).toLocal() : null);
                }

                switch (status) {
                  case 'PLACED':
                    displayStatus = 'New Order';
                    statusColor = Colors.grey;
                    break;
                  case 'PREPARING':
                    displayStatus = 'Preparing';
                    statusColor = Colors.orange;
                    break;
                  case 'READY':
                    displayStatus = orderType == 'Delivery' ? 'Waiting for rider' : 'Ready for Pickup';
                    statusColor = const Color(0xFF10B981);
                    break;
                  case 'OUT_FOR_DELIVERY':
                    displayStatus = 'On the way';
                    statusColor = const Color(0xFF6366F1);
                    break;
                }

                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OrderHistoryScreen(
                          highlightOrderId: order['orderId']?.toString(),
                        ),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(typeIcon, size: 14, color: const Color(0xFF6366F1)),
                                const SizedBox(width: 4),
                                Text(
                                  orderType.toUpperCase(),
                                  style: const TextStyle(fontSize: 10, color: Color(0xFF6366F1), fontWeight: FontWeight.w900),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.open_with_rounded, size: 12, color: isDark ? Colors.white70 : Colors.black87),
                                      const SizedBox(width: 4),
                                      Text("Move", style: TextStyle(fontSize: 10, color: isDark ? Colors.white70 : Colors.black87, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (_ongoingOrders.length > 1)
                                  Text(
                                    '${index + 1}/${_ongoingOrders.length}',
                                    style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                order['canteen'] ?? 'Canteen',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: -0.5),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: statusColor.withOpacity(0.2)),
                              ),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 400),
                                transitionBuilder: (Widget child, Animation<double> animation) {
                                  return ScaleTransition(scale: animation, child: child);
                                },
                                child: _StatusWithTimer(
                                  key: ValueKey('$displayStatus${prepStartedAt?.toIso8601String()}'),
                                  baseStatus: displayStatus,
                                  prepStartedAt: prepStartedAt,
                                  estimatedPrepTime: prepTime,
                                  style: TextStyle(fontSize: 11, color: statusColor, fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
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
    super.key,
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
