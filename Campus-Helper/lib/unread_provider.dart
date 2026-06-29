import 'dart:async';
import 'package:flutter/material.dart';
import 'services/notification_service.dart';
import 'services/chat_service.dart';
import 'auth_provider.dart';

class UnreadProvider extends ChangeNotifier {
  int _notificationCount = 0;
  int _chatCount = 0;
  Timer? _timer;

  int get notificationCount => _notificationCount;
  int get chatCount => _chatCount;
  int get totalUnread => _notificationCount + _chatCount;

  void updatePolling(AuthProvider auth) {
    _timer?.cancel();
    if (auth.status == AuthStatus.loggedIn && auth.email.isNotEmpty) {

      _fetch(auth);

      _timer = Timer.periodic(const Duration(seconds: 10), (t) => _fetch(auth));
    } else {
      _notificationCount = 0;
      _chatCount = 0;
      notifyListeners();
    }
  }

  Future<void> _fetch(AuthProvider auth) async {
    try {
      final nTask = NotificationService.getUnreadCount(auth.email);
      final cTask = ChatService.getUnreadCount(auth.username ?? "");

      final results = await Future.wait([nTask, cTask]);

      bool changed = false;
      if (results[0] != _notificationCount) {
        _notificationCount = results[0];
        changed = true;
      }
      if (results[1] != _chatCount) {
        _chatCount = results[1];
        changed = true;
      }

      if (changed) notifyListeners();
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
