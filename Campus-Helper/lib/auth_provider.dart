import './utils/api_client.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

enum AuthStatus { loading, unknown, guest, loggedIn }

class AuthProvider extends ChangeNotifier {
  AuthStatus _status = AuthStatus.loading;
  AuthStatus get status => _status;

  String? _userId;
  String? _name;
  String? _email;
  String? _hall;
  String? _phone;
  String? _username;
  String? _token;

  String get userId   => _userId ?? '';
  String get name     => _name  ?? 'Guest';
  String get email    => _email ?? 'Not logged in';
  String get hall     => _hall  ?? '';
  String get userPhone => _phone ?? '';
  String? get username => _username;
  String get token     => _token ?? '';
  String get userRoll  => '';   
  String get fcmToken  => '';   

  static const String baseUrl =
      "https://campus-helper-backend-betaedition.onrender.com";

  bool _isDisposed = false;

  AuthProvider() {
    _loadAuthStatus();
    ApiClient.onUnauthorized = () {
      if (_status == AuthStatus.loggedIn) {
        logout();
      }
    };
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_isDisposed) super.notifyListeners();
  }

  Future<void> _loadAuthStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final statusStr = prefs.getString('auth_status');

      _userId = prefs.getString('user_id');
      _name   = prefs.getString('user_name');
      _email  = prefs.getString('user_email');
      _hall   = prefs.getString('user_hall');
      _phone  = prefs.getString('user_phone');

      final tempUsername = prefs.getString('user_username');
      _username = (tempUsername != null && tempUsername.isNotEmpty) ? tempUsername : null;

      _token  = prefs.getString('jwt_token');

      if (statusStr == 'guest') {
        _status = AuthStatus.guest;
      } else if (statusStr == 'logged_in') {
        _status = AuthStatus.loggedIn;
      } else {
        _status = AuthStatus.unknown;
      }
    } catch (e) {
      _status = AuthStatus.unknown;
    } finally {
      notifyListeners();
    }
  }

  Future<bool> register({
    required String name,
    required String hall,
    required String email,
    required String password,
    required String phone,
  }) async {
    try {
      final response = await ApiClient.post(
        Uri.parse("$baseUrl/auth/register"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "name": name,
          "hall": hall,
          "email": email,
          "password": password,
          "phone": phone,
        }),
      );

      final data = jsonDecode(response.body);
      return response.statusCode == 200 && data["success"] == true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> verifyOtp({
    required String email,
    required String otp,
  }) async {
    try {
      final response = await ApiClient.post(
        Uri.parse("$baseUrl/auth/verify-otp"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": email, "otp": otp}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data["success"] == true) {
        await _saveAndSetUser(data["user"], token: data["token"]);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await ApiClient.post(
        Uri.parse("$baseUrl/auth/login"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": email, "password": password}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data["success"] == true) {
        await _saveAndSetUser(data["user"], token: data["token"]);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<void> _saveAndSetUser(Map<String, dynamic> user, {String? token}) async {
    final prefs = await SharedPreferences.getInstance();

    final id   = user["id"]?.toString()   ?? '';
    final name = user["name"]?.toString() ?? '';
    final mail = user["email"]?.toString() ?? '';
    final hall = user["hall"]?.toString()  ?? '';

    await prefs.setString('auth_status', 'logged_in');
    await prefs.setString('user_id',    id);
    await prefs.setString('user_name',  name);
    await prefs.setString('user_email', mail);
    await prefs.setString('user_hall',  hall);
    await prefs.setString('user_phone', user["phone"]?.toString() ?? '');
    final tempU = user["username"]?.toString();
    if (tempU != null && tempU.isNotEmpty) {
      await prefs.setString('user_username', tempU);
    } else {
      await prefs.remove('user_username');
    }

    if (token != null) {
      await prefs.setString('jwt_token', token);
      _token = token;
    }

    _userId = id;
    _name   = name;
    _email  = mail;
    _hall   = hall;
    _phone  = user["phone"]?.toString() ?? '';
    _username = (tempU != null && tempU.isNotEmpty) ? tempU : null;
    _status = AuthStatus.loggedIn;

    notifyListeners();
  }

  Future<void> continueAsGuest() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_status', 'guest');

    _userId = null;
    _name   = null;
    _email  = null;
    _hall   = null;
    _hall   = null;
    _phone  = null;
    _username = null;
    _status = AuthStatus.guest;

    notifyListeners();
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('auth_status');
    await prefs.remove('user_id');
    await prefs.remove('user_name');
    await prefs.remove('user_email');
    await prefs.remove('user_hall');
    await prefs.remove('user_username');
    await prefs.remove('jwt_token');

    _userId = null;
    _name   = null;
    _email  = null;
    _hall   = null;
    _phone  = null;
    _username = null;
    _token = null;
    _status = AuthStatus.unknown;

    notifyListeners();
  }

  Future<bool> sendForgotPasswordOtp({required String email}) async {
    try {
      final response = await ApiClient.post(
        Uri.parse("$baseUrl/auth/forgot-password/send-otp"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": email}),
      );
      final data = jsonDecode(response.body);
      return response.statusCode == 200 && data["success"] == true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> resetPassword({required String email, required String otp, required String newPassword}) async {
    try {
      final response = await ApiClient.post(
        Uri.parse("$baseUrl/auth/forgot-password/reset"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": email,
          "otp": otp,
          "newPassword": newPassword,
        }),
      );
      final data = jsonDecode(response.body);
      return response.statusCode == 200 && data["success"] == true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateProfile({
    String? name,
    String? hall,
    String? phone,
  }) async {
    try {
      final response = await ApiClient.post(
        Uri.parse("$baseUrl/auth/update"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "userId": _userId,
          "name": name,
          "hall": hall,
          "phone": phone,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data["success"] == true) {
        await _saveAndSetUser(data["user"]);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> createUsername(String rawUsername) async {
    try {
      final response = await ApiClient.post(
        Uri.parse("$baseUrl/user/create-username"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": _email, "username": rawUsername}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data["success"] == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_username', data["username"]);
        _username = data["username"];
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
}

