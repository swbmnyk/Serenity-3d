import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:async';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'local_notifications.dart';

const String BACKEND_BASE = 'https://campus-helper-backend-betaedition.onrender.com';

class AdminOrder {
  final String orderId;
  final String canteen;
  final String? canteenId;
  final Map<String, int> items;
  final int totalAmount;
  final String status;        
  final String orderStatus;   
  final String orderType;
  final String? deliveryLocation;
  final String? deliveryDetails;
  final String createdAt;
  final String? _pickupCode;
  final String? _deliveryCode;

  final String? userName;
  final String? userEmail;
  final String? userHall;
  final String? userPhone;
  final String? riderPhone;

  final int estimatedPrepTime;
  final DateTime? prepStartedAt;
  final String? instructions;

  String get pickupCode =>
      _pickupCode ?? (orderId.length >= 4 ? orderId.substring(0, 4).toUpperCase() : orderId.toUpperCase());

  String get deliveryCode =>
      _deliveryCode ?? (orderId.length >= 4
          ? orderId.substring(orderId.length - 4).toUpperCase()
          : orderId.toUpperCase());

  AdminOrder({
    required this.orderId,
    required this.canteen,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.orderStatus,
    required this.orderType,
    this.deliveryLocation,
    this.deliveryDetails,
    required this.createdAt,
    this.userName,
    this.userEmail,
    this.userHall,
    this.userPhone,
    this.riderPhone,
    this.estimatedPrepTime = 0,
    this.prepStartedAt,
    this.instructions,
    this.cancellationReason,
    this.canteenId,
    String? pickupCode,
    String? deliveryCode,
  })  : _pickupCode = pickupCode,
        _deliveryCode = deliveryCode;

  final String? cancellationReason;

  factory AdminOrder.fromJson(Map<String, dynamic> json) {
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

    return AdminOrder(
      orderId:          json['orderId'] ?? '',
      canteen:          json['canteen'] ?? '',
      canteenId:        json['canteenId'],
      items:            parsedItems,
      totalAmount:      (json['totalAmount'] as num?)?.toInt() ?? 0,
      status:           json['status'] ?? 'PENDING_PAYMENT',
      orderStatus:      json['orderStatus'] ?? 'PLACED',
      orderType:        json['orderType'] ?? 'Takeaway',
      deliveryLocation: json['deliveryLocation'],
      deliveryDetails:  json['deliveryDetails'],
      createdAt:        dateStr,
      userName:         json['userName'],
      userEmail:        json['userEmail'],
      userHall:         json['userHall'],
      userPhone:        json['userPhone'],
      riderPhone:       json['riderPhone'],
      instructions:     json['instructions'],
      cancellationReason: json['cancellationReason'],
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

  AdminOrder copyWithOrderStatus(String newOrderStatus) {
    return AdminOrder(
      orderId:          orderId,
      canteen:          canteen,
      items:            items,
      totalAmount:      totalAmount,
      status:           status,
      orderStatus:      newOrderStatus,
      orderType:        orderType,
      deliveryLocation: deliveryLocation,
      deliveryDetails:  deliveryDetails,
      createdAt:        createdAt,
      userName:         userName,
      userEmail:        userEmail,
      userHall:         userHall,
      userPhone:        userPhone,
      riderPhone:       riderPhone,
      estimatedPrepTime: estimatedPrepTime,
      prepStartedAt:    prepStartedAt,
      instructions:     instructions,
      cancellationReason: cancellationReason,
      canteenId:        canteenId,
      pickupCode:       _pickupCode,
      deliveryCode:     _deliveryCode,
    );
  }
}

class AdminProvider extends ChangeNotifier {
  String? _canteen;
  List<AdminOrder> _orders = [];
  bool _loading = false;
  String? _error;
  String _filterStatus = 'ACTION_REQUIRED';

  final Set<String> _processingOrders = {};

  String? _recentlyChangedId;
  String? get recentlyChangedId => _recentlyChangedId;

  final Set<String> _notifiedIds = {};

  bool _isFirstFetch = true;
  final Set<String> _unseenNewIds = {};
  final Set<String> _expiredTimerIds = {};

  bool hasMarker(String filter) {
    if (filter == 'NEW') return _unseenNewIds.isNotEmpty;
    if (filter == 'PREPARING') return _expiredTimerIds.isNotEmpty;
    return false;
  }

  void clearMarkers(String filter) {
    if (filter == 'NEW') _unseenNewIds.clear();
    if (filter == 'PREPARING') _expiredTimerIds.clear();
    notifyListeners();
  }

  String? get canteen => _canteen;
  bool get loading => _loading;
  String? get error => _error;
  String get filterStatus => _filterStatus;

  String _canteenPhone = '';
  String get canteenPhone => _canteenPhone;

  List<dynamic> _menuSections = [];
  List<dynamic> get menuSections => _menuSections;

  String _canteenStatus = 'Open';
  String get canteenStatus => _canteenStatus;

  int _packagingFee = 0;
  int get packagingFee => _packagingFee;

  final Map<String, String> _canteenMapping = {
    'AZAD Canteen': 'azad_hall',
    'LLR Canteen': 'llr_canteen',
    'VS Canteen': 'vs_canteen',
    'HJB Canteen': 'hjb_canteen',
    'RK Canteen': 'rk_hall',
    'RP Canteen': 'rp_canteen',
  };

  List<String> get availableCanteens => _canteenMapping.keys.toList();

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('saved_canteen');
    if (saved != null && _canteenMapping.containsKey(saved)) {
      _canteen = saved;
      fetchOrders();
      fetchMenu();
      fetchCanteenStatus();
      fetchCanteenProfile();
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('saved_canteen');
    _canteen = null;
    notifyListeners();
  }

  String? get canteenId => _canteen != null ? _canteenMapping[_canteen] : null;

  bool isOrderProcessing(String orderId) => _processingOrders.contains(orderId);

  List<AdminOrder> get allCanteenOrders {
    return _orders.where((o) => 
      o.canteenId == canteenId || 
      (o.canteen.toLowerCase().trim() == _canteen?.toLowerCase().trim())
    ).toList();
  }

  List<AdminOrder> get orders {
    final canteenOrders = allCanteenOrders;
    if (_filterStatus == 'ALL') return canteenOrders;

    if (_filterStatus == 'NEW') {
      return canteenOrders.where((o) => o.orderStatus == 'PLACED').toList();
    }

    if (_filterStatus == 'PREPARING') {
      return canteenOrders.where((o) => o.orderStatus == 'PREPARING').toList();
    }

    if (_filterStatus == 'READY') {
      return canteenOrders.where((o) => o.orderStatus == 'READY').toList();
    }

    if (_filterStatus == 'ACTION_REQUIRED') {
      return canteenOrders
          .where((o) => o.orderStatus == 'PLACED' || o.orderStatus == 'PREPARING' || o.orderStatus == 'READY')
          .toList();
    }

    return canteenOrders
        .where((o) => o.orderStatus == _filterStatus)
        .toList();
  }

  Future<void> setCanteen(String canteen) async {
    _canteen = canteen;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_canteen', canteen);
    fetchOrders();
    fetchMenu();
    fetchCanteenStatus();
  }

  void setFilter(String status) {
    _filterStatus = status;
    notifyListeners();
  }

  Future<void> fetchOrders({bool silent = false}) async {
    if (_loading && !silent) return; 

    if (!silent) {
      _loading = true;
      _error = null;
      notifyListeners();
    }

    try {
      final resp =
          await http.get(Uri.parse('$BACKEND_BASE/admin/orders'));
      if (resp.statusCode == 200) {
        final list = jsonDecode(resp.body) as List;
        var parsed = list
            .map((e) => AdminOrder.fromJson(e as Map<String, dynamic>))
            .where((o) => o.status != 'PENDING_PAYMENT' && o.status != 'PENDING')
            .where((o) => 
              o.canteenId == canteenId || 
              (o.canteen.toLowerCase().trim() == _canteen?.toLowerCase().trim())
            ).toList();

        _error = null; 

        parsed.sort((a, b) {
          bool aDone = a.orderStatus == 'DELIVERED' || a.orderStatus == 'PICKED_UP' || a.orderStatus == 'CANCELLED';
          bool bDone = b.orderStatus == 'DELIVERED' || b.orderStatus == 'PICKED_UP' || b.orderStatus == 'CANCELLED';
          if (aDone && !bDone) return 1;
          if (!aDone && bDone) return -1;
          return b.createdAt.compareTo(a.createdAt);
        });

        if (!_isFirstFetch) {
          for (var newO in parsed) {

            var oldO = _orders.cast<AdminOrder?>().firstWhere((o) => o!.orderId == newO.orderId, orElse: () => null);
            if (oldO != null && oldO.orderStatus != newO.orderStatus) {
              FlutterRingtonePlayer().playNotification();
              _recentlyChangedId = newO.orderId;
              Timer(const Duration(seconds: 4), () {
                _recentlyChangedId = null;
                notifyListeners();
              });
            }

            if (!_notifiedIds.contains(newO.orderId)) {
              _notifiedIds.add(newO.orderId);
              _unseenNewIds.add(newO.orderId);
              LocalNotifications.showNotification(
                id: newO.orderId.hashCode,
                title: 'New Order! 🍔',
                body: 'Order #${newO.orderId.substring(0, 8).toUpperCase()} just arrived!',
              );
            }
          }
        } else {
          for (var o in parsed) {
            _notifiedIds.add(o.orderId);
          }
          _isFirstFetch = false;
        }

        _orders = parsed;
        _checkExpiredTimers();
      } else {
        _error = 'Server error ${resp.statusCode}';
      }
    } catch (e) {
      _error = 'Could not connect to server';
    }

    _loading = false;
    notifyListeners();
  }

  void _checkExpiredTimers() {
    bool changed = false;
    for (var o in _orders) {
      if (o.orderStatus == 'PREPARING' && o.prepStartedAt != null && o.estimatedPrepTime > 0) {
        final expiry = o.prepStartedAt!.add(Duration(minutes: o.estimatedPrepTime));
        if (DateTime.now().isAfter(expiry)) {
          if (!_expiredTimerIds.contains(o.orderId)) {
            _expiredTimerIds.add(o.orderId);
            changed = true;
            LocalNotifications.showNotification(
              id: (o.orderId + '_timer').hashCode,
              title: 'Timer Finished!',
              body: 'Order #${o.orderId.substring(0, 8).toUpperCase()} is ready for handover!',
            );
          }
        }
      }
    }
    if (changed) notifyListeners();
  }

  String? _lastStatusError;
  String? get lastStatusError => _lastStatusError;

  Future<bool> updateOrderStatus(String orderId, String newStatus, {int? prepTime, String? cancelReason}) async {

    _processingOrders.add(orderId);
    _lastStatusError = null;
    notifyListeners();

    try {
      final resp = await http.patch(
        Uri.parse('$BACKEND_BASE/order/$orderId/status'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'status': newStatus,
          if (prepTime != null) 'estimatedPrepTime': prepTime,
          if (cancelReason != null) 'cancellationReason': cancelReason,
        }),
      );

      if (resp.statusCode == 200) {
        final idx = _orders.indexWhere((o) => o.orderId == orderId);
        if (idx != -1) {
          _orders[idx] = _orders[idx].copyWithOrderStatus(newStatus);
        }
        return true;
      } else {
        _lastStatusError = 'Server returned ${resp.statusCode}. Is the backend deployed?';
        debugPrint('Update status failed: ${resp.statusCode} ${resp.body}');
        return false;
      }
    } catch (e) {
      _lastStatusError = 'Could not connect to server: $e';
      debugPrint('Update status error: $e');
      return false;
    } finally {

      _processingOrders.remove(orderId);
      notifyListeners();
    }
  }

  Future<void> fetchMenu() async {
    if (canteenId == null) return;
    try {
      final resp = await http.get(Uri.parse('$BACKEND_BASE/menu/$canteenId'));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        _menuSections = data['sections'] ?? [];
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Fetch menu error: $e');
    }
  }

  Future<bool> addMenuItem({
    required String category,
    required String name,
    required double price,
    required bool isVeg,
  }) async {
    if (canteenId == null) return false;
    try {
      final String id = '${name.toLowerCase().replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}';
      final resp = await http.post(
        Uri.parse('$BACKEND_BASE/menu/$canteenId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'id': id,
          'category': category,
          'name': name,
          'price': price,
          'isVeg': isVeg,
        }),
      );
      if (resp.statusCode == 201) {
        await fetchMenu();
        return true;
      }
    } catch (e) {
      debugPrint('Add menu item error: $e');
    }
    return false;
  }

  Future<void> reorderSections(int oldIndex, int newIndex) async {
    if (canteenId == null) return;
    if (oldIndex < newIndex) newIndex -= 1;

    final section = _menuSections.removeAt(oldIndex);
    _menuSections.insert(newIndex, section);
    notifyListeners();

    final List<Map<String, dynamic>> updates = [];
    for (int i = 0; i < _menuSections.length; i++) {
        final currentSection = _menuSections[i];
        currentSection['sectionOrder'] = i;
        final List items = currentSection['items'] ?? [];
        for (var item in items) {
            updates.add({
                'mongoId': item['_id'],
                'sectionOrder': i,
            });
        }
    }

    try {
      await http.put(
        Uri.parse('$BACKEND_BASE/menu/$canteenId/reorder'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'updates': updates}),
      );
    } catch (e) {
      debugPrint('Reorder sections error: $e');
    }
  }

  Future<void> reorderItemsWithinCategory(String category, int oldIndex, int newIndex) async {
    if (canteenId == null) return;
    final sectionIdx = _menuSections.indexWhere((s) => s['title'] == category);
    if (sectionIdx == -1) return;

    if (oldIndex < newIndex) newIndex -= 1;

    final List items = List.from(_menuSections[sectionIdx]['items']);
    final item = items.removeAt(oldIndex);
    items.insert(newIndex, item);
    _menuSections[sectionIdx]['items'] = items;
    notifyListeners();

    final List<Map<String, dynamic>> updates = [];
    for (int i = 0; i < items.length; i++) {
      updates.add({
        'mongoId': items[i]['_id'],
        'itemOrder': i,
      });
    }

    try {
      await http.put(
        Uri.parse('$BACKEND_BASE/menu/$canteenId/reorder'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'updates': updates}),
      );
    } catch (e) {
      debugPrint('Reorder items error: $e');
    }
  }

  Future<bool> toggleCategoryAvailability(String category, bool isAvailable) async {
    if (canteenId == null) return false;

    final sectionIdx = _menuSections.indexWhere((s) => s['title'] == category);
    if (sectionIdx == -1) return false;

    final List items = _menuSections[sectionIdx]['items'];
    for (var item in items) {
      item['isAvailable'] = isAvailable;
    }
    notifyListeners();

    try {
      final List<Future<http.Response>> futures = items.map((item) {
        return http.patch(
          Uri.parse('$BACKEND_BASE/menu/item/${item['_id']}'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'isAvailable': isAvailable}),
        );
      }).toList();

      final responses = await Future.wait(futures);
      final allSuccess = responses.every((r) => r.statusCode == 200);

      if (allSuccess) {

        await fetchMenu();
      }
      return allSuccess;
    } catch (e) {
      debugPrint('Toggle category error: $e');
      return false;
    }
  }

  Future<void> reorderItems(String category, int oldIndex, int newIndex) async {
    if (canteenId == null) return;
    final sectionIdx = _menuSections.indexWhere((s) => s['title'] == category);
    if (sectionIdx == -1) return;

    if (oldIndex < newIndex) newIndex -= 1;

    final section = _menuSections[sectionIdx];
    final items = section['items'] as List;
    final item = items.removeAt(oldIndex);
    items.insert(newIndex, item);
    notifyListeners();

    final List<Map<String, dynamic>> updates = [];
    for (int i = 0; i < items.length; i++) {
        updates.add({
            'mongoId': items[i]['_id'],
            'itemOrder': i,
        });
    }

    try {
      await http.put(
        Uri.parse('$BACKEND_BASE/menu/$canteenId/reorder'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'updates': updates}),
      );
    } catch (e) {
      debugPrint('Reorder items error: $e');
      await fetchMenu(); 
    }
  }

  Future<bool> updateMenuItem({
    required String mongoId,
    String? name,
    double? price,
    bool? isVeg,
    bool? isAvailable,
    String? category,
  }) async {
    try {
      final resp = await http.patch(
        Uri.parse('$BACKEND_BASE/menu/item/$mongoId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          if (name != null) 'name': name,
          if (price != null) 'price': price,
          if (isVeg != null) 'isVeg': isVeg,
          if (isAvailable != null) 'isAvailable': isAvailable,
          if (category != null) 'category': category,
        }),
      );
      if (resp.statusCode == 200) {
        await fetchMenu();
        return true;
      }
    } catch (e) {
      debugPrint('Update menu item error: $e');
    }
    return false;
  }

  Future<bool> deleteMenuItem(String mongoId) async {
    try {
      final resp = await http.delete(Uri.parse('$BACKEND_BASE/menu/item/$mongoId'));
      if (resp.statusCode == 200) {
        await fetchMenu();
        return true;
      }
    } catch (e) {
      debugPrint('Delete menu item error: $e');
    }
    return false;
  }

  Future<void> updateItemAvailability(String mongoId, bool isAvailable) async {

    for (var section in _menuSections) {
      if (section['items'] != null) {
        for (var item in section['items']) {
          if (item['_id'] == mongoId) {
            item['isAvailable'] = isAvailable;
            break;
          }
        }
      }
    }
    notifyListeners();

    final success = await updateMenuItem(mongoId: mongoId, isAvailable: isAvailable);

    if (!success) {
      await fetchMenu();
    }
  }

  Future<void> fetchCanteenStatus() async {
    if (canteenId == null) return;
    try {
      final resp = await http.get(Uri.parse('$BACKEND_BASE/menu/canteens'));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final canteens = data['canteens'] as List;
        final myCanteen = canteens.firstWhere((c) => c['id'] == canteenId, orElse: () => null);
        if (myCanteen != null) {
          _canteenStatus = myCanteen['status'] ?? 'Open';
          _packagingFee = (myCanteen['packagingFee'] as num?)?.toInt() ?? 0;
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Fetch canteen status error: $e');
    }
  }

  Future<void> toggleCanteenStatus() async {
    if (canteenId == null) return;

    final newStatus = _canteenStatus == 'Open' ? 'Closed' : 'Open';
    _canteenStatus = newStatus;
    notifyListeners();

    try {
      final resp = await http.patch(
        Uri.parse('$BACKEND_BASE/menu/canteen/$canteenId/status'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'status': newStatus}),
      );
      if (resp.statusCode != 200) {

        _canteenStatus = newStatus == 'Open' ? 'Closed' : 'Open';
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Toggle canteen status error: $e');
      _canteenStatus = newStatus == 'Open' ? 'Closed' : 'Open';
      notifyListeners();
    }
  }

  Future<void> updateCanteenStatus(String newStatus) async {
    if (canteenId == null) return;
    _canteenStatus = newStatus;
    notifyListeners();

    try {
      final resp = await http.patch(
        Uri.parse('$BACKEND_BASE/menu/canteen/$canteenId/status'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'status': newStatus}),
      );
      if (resp.statusCode != 200) {
        _canteenStatus = newStatus == 'Open' ? 'Closed' : 'Open';
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Update canteen status error: $e');
      _canteenStatus = newStatus == 'Open' ? 'Closed' : 'Open';
      notifyListeners();
    }
  }

  Future<void> updatePackagingFee(int fee) async {
    if (canteenId == null) return;
    final oldFee = _packagingFee;
    _packagingFee = fee;
    notifyListeners();

    try {
      final resp = await http.patch(
        Uri.parse('$BACKEND_BASE/menu/canteen/$canteenId/fee'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'packagingFee': fee}),
      );
      if (resp.statusCode != 200) {
        _packagingFee = oldFee;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Update packaging fee error: $e');
      _packagingFee = oldFee;
      notifyListeners();
    }
  }

  Future<void> fetchCanteenProfile() async {
    if (canteenId == null) return;
    try {
      final resp = await http.get(Uri.parse('$BACKEND_BASE/menu/canteen/$canteenId'));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        _canteenPhone = data['phone'] ?? '';
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Fetch canteen profile error: $e');
    }
  }

  Future<bool> updateCanteenPhone(String phone) async {
    if (canteenId == null) return false;
    try {
      final resp = await http.patch(
        Uri.parse('$BACKEND_BASE/menu/canteen/$canteenId/phone'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'phone': phone}),
      );
      if (resp.statusCode == 200) {
        _canteenPhone = phone;
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Update canteen phone error: $e');
    }
    return false;
  }
}
