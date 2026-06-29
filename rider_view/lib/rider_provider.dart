import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:async';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'local_notifications.dart';

const String BACKEND_BASE = 'https://campus-helper-backend-betaedition.onrender.com';

class DeliveryOrder {
  final String orderId;
  final String canteen;
  final Map<String, int> items;
  final int totalAmount;
  final String status;        
  final String orderStatus;   
  final String orderType;
  final String? deliveryLocation;
  final String? deliveryDetails;
  final String? userName;
  final String? userHall;
  final String? userPhone;
  final String? canteenPhone;
  final String createdAt;
  final String? _pickupCode;
  final String? _deliveryCode;

  final int estimatedPrepTime;
  final DateTime? prepStartedAt;
  final String? instructions;

  String get pickupCode =>
      _pickupCode ?? (orderId.length >= 4 ? orderId.substring(0, 4).toUpperCase() : orderId.toUpperCase());

  String get deliveryCode =>
      _deliveryCode ?? (orderId.length >= 4
          ? orderId.substring(orderId.length - 4).toUpperCase()
          : orderId.toUpperCase());

  DeliveryOrder({
    required this.orderId,
    required this.canteen,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.orderStatus,
    required this.orderType,
    this.deliveryLocation,
    this.deliveryDetails,
    this.userName,
    this.userHall,
    this.userPhone,
    this.canteenPhone,
    required this.createdAt,
    this.estimatedPrepTime = 0,
    this.prepStartedAt,
    this.instructions,
    String? pickupCode,
    String? deliveryCode,
  })  : _pickupCode = pickupCode,
        _deliveryCode = deliveryCode;

  factory DeliveryOrder.fromJson(Map<String, dynamic> json) {
    Map<String, int> parsedItems = {};
    if (json['items'] != null) {
      final raw = Map<String, dynamic>.from(json['items'] as Map);
      raw.forEach((k, v) => parsedItems[k] = (v as num).toInt());
    }

    String dateStr = '';
    final createdAt = json['createdAt'];
    if (createdAt is String) {
      dateStr = createdAt;
    } else if (createdAt is Map) {
      dateStr = createdAt['\$date'] ?? '';
    }

    return DeliveryOrder(
      orderId:          json['orderId'] ?? '',
      canteen:          json['canteen'] ?? '',
      items:            parsedItems,
      totalAmount:      (json['totalAmount'] as num?)?.toInt() ?? 0,
      status:           json['status'] ?? 'PENDING_PAYMENT',
      orderStatus:      json['orderStatus'] ?? 'PLACED',
      orderType:        json['orderType'] ?? 'Takeaway',
      deliveryLocation: json['deliveryLocation'],
      deliveryDetails:  json['deliveryDetails'],
      userName:         json['userName'],
      userHall:         json['userHall'],
      userPhone:        json['userPhone'],
      canteenPhone:     json['canteenPhone'],
      createdAt:        dateStr,
      instructions:     json['instructions'],
      estimatedPrepTime: (json['estimatedPrepTime'] as num?)?.toInt() ?? 0,
      pickupCode:       json['pickupCode'],
      deliveryCode:     json['deliveryCode'],
      prepStartedAt:    json['prepStartedAt'] == null 
          ? null 
          : (json['prepStartedAt'] is String 
              ? DateTime.parse(json['prepStartedAt']).toLocal() 
              : (json['prepStartedAt'] is Map && json['prepStartedAt']['\$date'] != null 
                  ? DateTime.parse(json['prepStartedAt']['\$date']).toLocal() 
                  : null)),
    );
  }

  DeliveryOrder copyWithOrderStatus(String newStatus) {
    return DeliveryOrder(
      orderId:          orderId,
      canteen:          canteen,
      items:            items,
      totalAmount:      totalAmount,
      status:           status,
      orderStatus:      newStatus,
      orderType:        orderType,
      deliveryLocation: deliveryLocation,
      deliveryDetails:  deliveryDetails,
      userName:         userName,
      userHall:         userHall,
      userPhone:        userPhone,
      canteenPhone:     canteenPhone,
      createdAt:        createdAt,
      estimatedPrepTime: estimatedPrepTime,
      prepStartedAt:    prepStartedAt,
      instructions:     instructions,
      pickupCode:       _pickupCode,
      deliveryCode:     _deliveryCode,
    );
  }
}

class RiderProvider extends ChangeNotifier {
  String _riderName = '';
  List<DeliveryOrder> _allOrders = [];
  bool _loading = false;
  String? _error;
  String? _recentlyChangedId;
  String? get recentlyChangedId => _recentlyChangedId;

  final Set<String> _notifiedIds = {};

  bool _isFirstFetch = true;

  String get riderName => _riderName;
  bool get loading => _loading;
  String? get error => _error;

  void setRiderName(String name) {
    _riderName = name;
    fetchOrders();
    _loadRiderPhone();
  }

  String _riderPhone = '';
  String get riderPhone => _riderPhone;

  Future<void> _loadRiderPhone() async {
    final prefs = await SharedPreferences.getInstance();
    _riderPhone = prefs.getString('rider_phone') ?? '';
    notifyListeners();
  }

  Future<void> setRiderPhone(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('rider_phone', phone);
    _riderPhone = phone;
    notifyListeners();
  }

  List<DeliveryOrder> get activeDeliveries {
    return _allOrders
        .where((o) =>
            o.status == 'PAID' &&
            o.orderType == 'Delivery' &&
            ['PLACED', 'PREPARING', 'READY', 'PICKED_UP', 'OUT_FOR_DELIVERY', 'DELIVERED'].contains(o.orderStatus))
        .toList();
  }

  Future<void> fetchOrders({bool silent = false}) async {
    if (_loading && !silent) return;

    if (!silent) {
      _loading = true;
      _error = null;
      notifyListeners();
    }

    try {
      final resp = await http.get(Uri.parse('$BACKEND_BASE/admin/orders'));
      if (resp.statusCode == 200) {
        final list = jsonDecode(resp.body) as List;
        var parsed = list
            .map((e) => DeliveryOrder.fromJson(e as Map<String, dynamic>))
            .where((o) => o.status != 'PENDING_PAYMENT' && o.status != 'PENDING')
            .toList();

        _error = null; 

        parsed.sort((a, b) {

          bool aDone = a.orderStatus == 'DELIVERED' || a.orderStatus == 'PICKED_UP' || a.orderStatus == 'CANCELLED';
          bool bDone = b.orderStatus == 'DELIVERED' || b.orderStatus == 'PICKED_UP' || b.orderStatus == 'CANCELLED';
          if (aDone && !bDone) return 1;
          if (!aDone && bDone) return -1;
          if (aDone && bDone) return b.createdAt.compareTo(a.createdAt);

          if (a.orderStatus == 'READY' && b.orderStatus != 'READY') return -1;
          if (a.orderStatus != 'READY' && b.orderStatus == 'READY') return 1;

          int aRemaining = 999999;
          if (a.orderStatus == 'PREPARING' && a.prepStartedAt != null) {
            aRemaining = (a.estimatedPrepTime * 60) - DateTime.now().difference(a.prepStartedAt!).inSeconds;
          } else if (a.orderStatus == 'PLACED') {
            aRemaining = a.estimatedPrepTime * 60;
          }

          int bRemaining = 999999;
          if (b.orderStatus == 'PREPARING' && b.prepStartedAt != null) {
            bRemaining = (b.estimatedPrepTime * 60) - DateTime.now().difference(b.prepStartedAt!).inSeconds;
          } else if (b.orderStatus == 'PLACED') {
            bRemaining = b.estimatedPrepTime * 60;
          }

          if (aRemaining != bRemaining) return aRemaining.compareTo(bRemaining);

          return b.createdAt.compareTo(a.createdAt);
        });

        if (!_isFirstFetch) {
          for (var newO in parsed) {

            var oldO = _allOrders.cast<DeliveryOrder?>().firstWhere((o) => o!.orderId == newO.orderId, orElse: () => null);
            if (oldO != null && oldO.orderStatus != newO.orderStatus) {
              FlutterRingtonePlayer().playNotification();
              _recentlyChangedId = newO.orderId;
              Timer(const Duration(seconds: 4), () {
                _recentlyChangedId = null;
                notifyListeners();
              });

              if (newO.orderStatus == 'READY' && oldO.orderStatus != 'READY') {
                LocalNotifications.showNotification(
                  id: newO.orderId.hashCode,
                  title: 'Order Ready! 🍱',
                  body: 'Order #${newO.orderId.substring(0, 8).toUpperCase()} from ${newO.canteen} is ready for pickup!',
                );
              }
              break; 
            }

            if (!_notifiedIds.contains(newO.orderId)) {
              _notifiedIds.add(newO.orderId);

              if (newO.orderType == 'Delivery' && ['PLACED', 'PREPARING', 'READY'].contains(newO.orderStatus)) {
                LocalNotifications.showNotification(
                  id: newO.orderId.hashCode,
                  title: 'New Delivery Available! 🛵',
                  body: '${newO.canteen} has a new delivery order #${newO.orderId.substring(0, 8).toUpperCase()}',
                );
              }
            }
          }
        } else {

          for (var o in parsed) {
            _notifiedIds.add(o.orderId);
          }
          _isFirstFetch = false;
        }

        _allOrders = parsed;
      } else {
        _error = 'Server error ${resp.statusCode}';
      }
    } catch (e) {
      _error = 'Could not connect to server';
    }

    _loading = false;
    notifyListeners();
  }

  Future<bool> updateOrderStatus(String orderId, String newStatus) async {
    try {
      final resp = await http.patch(
        Uri.parse('$BACKEND_BASE/order/$orderId/status'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'status': newStatus,
          if (newStatus == 'OUT_FOR_DELIVERY') 'riderPhone': _riderPhone,
        }),
      );

      if (resp.statusCode == 200) {
        final idx = _allOrders.indexWhere((o) => o.orderId == orderId);
        if (idx != -1) {
          _allOrders[idx] = _allOrders[idx].copyWithOrderStatus(newStatus);
        }
        notifyListeners();
        return true;
      } else {
        debugPrint('Update status failed: ${resp.statusCode}');
        return false;
      }
    } catch (e) {
      debugPrint('Update status error: $e');
      return false;
    }
  }

  bool verifyCode(String orderId, String enteredCode, String action) {
    final order = _allOrders.firstWhere(
      (o) => o.orderId == orderId,
      orElse: () => throw Exception('Order not found'),
    );
    final expected =
        action == 'pickup' ? order.pickupCode : order.deliveryCode;
    return expected == enteredCode.trim().toUpperCase();
  }

  bool _isLocationSharingEnabled = false;
  bool get isLocationSharingEnabled => _isLocationSharingEnabled;
  Timer? _broadcastTimer;

  Future<void> loadLocationSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _isLocationSharingEnabled = prefs.getBool('share_location') ?? false;
    notifyListeners();
    if (_isLocationSharingEnabled) {
      _startBroadcasting();
    }
  }

  Future<void> toggleLocationSharing(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('share_location', enabled);
    _isLocationSharingEnabled = enabled;
    notifyListeners();

    if (enabled) {
      _startBroadcasting();
    } else {
      _stopBroadcasting();
    }
  }

  void _startBroadcasting() async {
    _broadcastTimer?.cancel();

    var status = await Permission.location.status;
    if (!status.isGranted) {
      status = await Permission.location.request();
      if (!status.isGranted) {
        _isLocationSharingEnabled = false;
        notifyListeners();
        return;
      }
    }

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return; 
    }

    _sendLocationUpdate();

    _broadcastTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_isLocationSharingEnabled) {
        _sendLocationUpdate();
      } else {
        _stopBroadcasting();
      }
    });
  }

  void _stopBroadcasting() {
    _broadcastTimer?.cancel();
    _broadcastTimer = null;

    if (_riderPhone.isNotEmpty) {
      http.delete(Uri.parse('$BACKEND_BASE/rider/location/$_riderPhone')).catchError((e) {
        debugPrint('Failed to stop broadcast on server: $e');
      });
    }
  }

  Future<void> _sendLocationUpdate() async {
    if (_riderPhone.isEmpty) return;

    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      await http.post(
        Uri.parse('$BACKEND_BASE/rider/location'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'riderPhone': _riderPhone,
          'lat': position.latitude,
          'lng': position.longitude,
          'speed': position.speed * 3.6,
          'heading': position.heading,
        }),
      );
    } catch (e) {
      debugPrint('Failed to send rider location update: $e');
    }
  }

  @override
  void dispose() {
    _broadcastTimer?.cancel();
    super.dispose();
  }
}
