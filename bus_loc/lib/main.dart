import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';

void main() {
  runApp(const BusLocApp());
}

class BusLocApp extends StatefulWidget {
  const BusLocApp({super.key});

  @override
  State<BusLocApp> createState() => _BusLocAppState();
}

class _BusLocAppState extends State<BusLocApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bus Driver Locator',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorSchemeSeed: const Color(0xFF6366F1),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFF6366F1),
        scaffoldBackgroundColor: const Color(0xFF0F172A),
      ),
      home: DriverDashboard(onToggleTheme: _toggleTheme, currentMode: _themeMode),
    );
  }
}

class DriverDashboard extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final ThemeMode currentMode;
  const DriverDashboard({super.key, required this.onToggleTheme, required this.currentMode});

  @override
  State<DriverDashboard> createState() => _DriverDashboardState();
}

class _DriverDashboardState extends State<DriverDashboard> {

  static const String BACKEND_URL = 'https://campus-helper-backend-betaedition.onrender.com';

  bool _isBroadcasting = false;
  String _selectedRoute = 'Up Route (Towards Nalanda)';
  Timer? _timer;
  Position? _currentPosition;
  int _updatesSent = 0;

  final List<String> _routes = [
    'Up Route (Towards Nalanda)',
    'Down Route (Towards RP/RK)',
  ];

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    var status = await Permission.location.status;
    if (!status.isGranted) {
      await Permission.location.request();
    }
  }

  Future<void> _toggleBroadcasting() async {
    if (_isBroadcasting) {
      _stopBroadcasting();
    } else {
      await _startBroadcasting();
    }
  }

  Future<void> _startBroadcasting() async {
    var status = await Permission.location.status;
    if (!status.isGranted) {
      status = await Permission.location.request();
      if (!status.isGranted) return;
    }

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enable GPS Services')),
      );
      return;
    }

    setState(() {
      _isBroadcasting = true;
      _updatesSent = 0;
    });

    _sendLocationUpdate();

    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      _sendLocationUpdate();
    });
  }

  void _stopBroadcasting() {
    _timer?.cancel();

    final String routeId = _selectedRoute.split(' ').first.toLowerCase();
    http.delete(Uri.parse('$BACKEND_URL/bus/location/$routeId')).catchError((e) {
      debugPrint('Failed to notify backend of stop: $e');
    });

    setState(() {
      _isBroadcasting = false;
    });
  }

  Future<void> _sendLocationUpdate() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _currentPosition = position;
      });

      String routeId = _selectedRoute.split(' ').first.toLowerCase();

      final response = await http.post(
        Uri.parse('$BACKEND_URL/bus/location'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'routeId': routeId,
          'lat': position.latitude,
          'lng': position.longitude,
          'speed': position.speed * 3.6,
          'heading': position.heading,
        }),
      );

      if (response.statusCode == 200) {
        setState(() {
          _updatesSent++;
        });
      }
    } catch (e) {
      debugPrint('Failed to send update: $e');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Broadcast', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: widget.onToggleTheme,
            icon: Icon(widget.currentMode == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.directions_bus_rounded, size: 80, color: Color(0xFF6366F1)),
            const SizedBox(height: 32),

            const Text(
              "Select Bus Route",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _RouteSelectionCard(
                    title: "UP ROUTE",
                    subtitle: "To Nalanda",
                    isSelected: _selectedRoute == _routes[0],
                    isDisabled: _isBroadcasting,
                    onTap: () => setState(() => _selectedRoute = _routes[0]),
                    color: Colors.blueAccent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _RouteSelectionCard(
                    title: "DOWN ROUTE",
                    subtitle: "To RP/RK",
                    isSelected: _selectedRoute == _routes[1],
                    isDisabled: _isBroadcasting,
                    onTap: () => setState(() => _selectedRoute = _routes[1]),
                    color: Colors.orangeAccent,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),

            ElevatedButton(
              onPressed: _toggleBroadcasting,
              style: ElevatedButton.styleFrom(
                backgroundColor: _isBroadcasting ? Colors.redAccent : const Color(0xFF10B981),
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(
                _isBroadcasting ? 'STOP BROADCASTING' : 'START BROADCASTING',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),

            const SizedBox(height: 48),

            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Text(
                    _isBroadcasting ? 'LIVE 🟢' : 'OFFLINE 🔴',
                    style: TextStyle(
                      fontSize: 20, 
                      fontWeight: FontWeight.bold,
                      color: _isBroadcasting ? const Color(0xFF10B981) : Colors.redAccent
                    ),
                  ),
                  const Divider(height: 30, color: Colors.white24),
                  if (_currentPosition != null) ...[
                    _buildStatRow('Lat', _currentPosition!.latitude.toStringAsFixed(6)),
                    const SizedBox(height: 8),
                    _buildStatRow('Lng', _currentPosition!.longitude.toStringAsFixed(6)),
                    const SizedBox(height: 8),
                    _buildStatRow('Speed', '${(_currentPosition!.speed * 3.6).toStringAsFixed(1)} km/h'),
                    const SizedBox(height: 8),
                    _buildStatRow('Updates Sent', _updatesSent.toString()),
                  ] else ...[
                    const Text('No location data yet', style: TextStyle(color: Colors.grey)),
                  ]
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

}

class _RouteSelectionCard extends StatelessWidget {
  final String title, subtitle;
  final bool isSelected, isDisabled;
  final VoidCallback onTap;
  final Color color;

  const _RouteSelectionCard({
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.isDisabled,
    required this.onTap,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isSelected ? color : (isDark ? Colors.white10 : Colors.black.withOpacity(0.05));

    return GestureDetector(
      onTap: isDisabled ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
        decoration: BoxDecoration(
          color: activeColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
          boxShadow: isSelected ? [BoxShadow(color: color.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))] : [],
        ),
        child: Column(
          children: [
            Icon(
              isSelected ? Icons.check_circle : Icons.circle_outlined,
              color: isSelected ? Colors.white : Colors.grey,
              size: 20,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
                color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 10,
                color: isSelected ? Colors.white70 : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _buildStatRow(String label, String val) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: const TextStyle(color: Colors.grey, fontSize: 16)),
      Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
    ],
  );
}

