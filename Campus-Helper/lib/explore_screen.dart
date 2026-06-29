import './utils/api_client.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'nalanda_navigation_screen.dart';
import 'map_screen.dart'; 

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  void _navigateTo(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF020617) : const Color(0xFFF1F5F9),
      body: ListView(

        physics: const BouncingScrollPhysics(), 
        padding: const EdgeInsets.fromLTRB(24, 64, 24, 100),
        children: [

          Text(
            'Campus Guide',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Essential tools for IIT KGP life',
            style: TextStyle(
              color: isDark ? Colors.white38 : Colors.black38, 
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 32),

          _ExploreHeroTile(
            title: 'Nalanda Navigation',
            subtitle: 'Classroom & complex finder',
            icon: Icons.account_balance_rounded,
            color: const Color(0xFFF59E0B),
            onTap: () => _navigateTo(context, const NavigationScreen()),
          ),

          const SizedBox(height: 16),

          _ExploreHeroTile(
            title: 'Campus Map',
            subtitle: 'Interactive layout & landmarks',
            icon: Icons.map_outlined,
            color: const Color(0xFF6366F1),
            onTap: () => _navigateTo(context, const CampusMapScreen()),
          ),

          const SizedBox(height: 16),

          _ExploreHeroTile(
            title: 'Bus Tracking',
            subtitle: 'Shuttle routes & schedules',
            icon: Icons.directions_bus_rounded,
            color: const Color(0xFF10B981),
            onTap: () => _navigateTo(context, const BusRouteScreen()),
          ),

          const SizedBox(height: 100),
        ],
      ),
    );
  }
}

class _ExploreHeroTile extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ExploreHeroTile({
    required this.title, 
    required this.subtitle, 
    required this.icon, 
    required this.color, 
    required this.onTap
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05)),
        boxShadow: [
          if(!isDark) BoxShadow(
            color: Colors.black.withOpacity(0.02), 
            blurRadius: 20, 
            offset: const Offset(0, 10)
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: -0.3),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

class BusRouteScreen extends StatefulWidget {
  const BusRouteScreen({super.key});

  @override
  State<BusRouteScreen> createState() => _BusRouteScreenState();
}

class _BusRouteScreenState extends State<BusRouteScreen> {
  static const String BACKEND_URL = 'https://campus-helper-backend-betaedition.onrender.com';

  List<Marker> _busMarkers = [];
  List<LatLng> _routePoints = [];
  Timer? _timer;

  final List<Map<String, dynamic>> _routeStops = [
    {'name': 'RP/RK', 'lat': 22.321056, 'lng': 87.307585, 'icon': Icons.business},
    {'name': 'LLR', 'lat': 22.321171, 'lng': 87.302996, 'icon': Icons.business},
    {'name': 'MMM', 'lat': 22.320923, 'lng': 87.301210, 'icon': Icons.business},
    {'name': 'LBS', 'lat': 22.320809, 'lng': 87.300501, 'icon': Icons.business},
    {'name': 'PAN Loop', 'lat': 22.318954, 'lng': 87.300619, 'icon': Icons.business},
    {'name': 'BCR Hospital', 'lat': 22.316932, 'lng': 87.301086, 'icon': Icons.local_hospital},
    {'name': 'MT Hall', 'lat': 22.316938, 'lng': 87.306257, 'icon': Icons.business},
    {'name': 'Vikramshila', 'lat': 22.317649, 'lng': 87.311466, 'icon': Icons.school},
    {'name': 'Nalanda', 'lat': 22.316998, 'lng': 87.317386, 'icon': Icons.school},
  ];

  @override
  void initState() {
    super.initState();
    _fetchRoadRoute();
    _fetchLiveBuses();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      _fetchLiveBuses();
    });
  }

  Future<void> _fetchRoadRoute() async {
    try {
      final coordinates = _routeStops.map((s) => '${s['lng']},${s['lat']}').join(';');
      final url = 'http://router.project-osrm.org/route/v1/driving/$coordinates?overview=full&geometries=geojson';

      final response = await ApiClient.get(Uri.parse(url));

      if (response.statusCode == 200 && mounted) {
        final data = jsonDecode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final coords = data['routes'][0]['geometry']['coordinates'] as List<dynamic>;

          setState(() {
            _routePoints = coords.map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble())).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching OSRM route: $e');
    }
  }

  Future<void> _fetchLiveBuses() async {
    try {
      final response = await ApiClient.get(Uri.parse('$BACKEND_URL/bus/live'));
      if (response.statusCode == 200 && mounted) {
        final List<dynamic> data = jsonDecode(response.body);

        setState(() {
          _busMarkers = data.map<Marker>((bus) {
            final double lat = bus['lat'] is double ? bus['lat'] : (bus['lat'] as num).toDouble();
            final double lng = bus['lng'] is double ? bus['lng'] : (bus['lng'] as num).toDouble();
            final double speed = bus['speed'] is double ? bus['speed'] : (bus['speed'] as num?)?.toDouble() ?? 0.0;
            final double heading = bus['heading'] is double ? bus['heading'] : (bus['heading'] as num?)?.toDouble() ?? 0.0;

            return Marker(
              point: LatLng(lat, lng),
              width: 80,
              height: 80,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [

                   Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${speed.toStringAsFixed(0)} km/h',
                      style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 2),

                  Transform.rotate(
                    angle: heading * (math.pi / 180),
                    child: const Icon(
                      Icons.navigation_rounded, 
                      color: Color(0xFF10B981), 
                      size: 32,
                    ),
                  ),
                ],
              ),
            );
          }).toList();
        });
      }
    } catch (e) {
      debugPrint('Error fetching buses: $e');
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
      backgroundColor: isDark ? const Color(0xFF020617) : const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Live Bus Tracking', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: LatLng(22.3149, 87.3105), 
              initialZoom: 15.0,
            ),
            children: [
              TileLayer(
                urlTemplate: isDark 
                  ? 'https://cartodb-basemaps-{s}.global.ssl.fastly.net/dark_all/{z}/{x}/{y}.png'
                  : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                subdomains: const ['a', 'b', 'c'],
                userAgentPackageName: 'com.campushelper.app',
              ),
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: _routePoints.isNotEmpty 
                        ? _routePoints 
                        : _routeStops.map((s) => LatLng(s['lat'] as double, s['lng'] as double)).toList(),
                    color: const Color(0xFF6366F1).withOpacity(0.6),
                    strokeWidth: 4.0,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [

                  ..._routeStops.map((s) {
                    return Marker(
                      point: LatLng(s['lat'] as double, s['lng'] as double),
                      width: 100, height: 60,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle, 
                              color: isDark ? const Color(0xFF0F172A) : Colors.white, 
                              border: Border.all(color: const Color(0xFF6366F1), width: 2),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 4)
                              ]
                            ),
                            child: Icon(s['icon'] as IconData, size: 14, color: const Color(0xFF6366F1)),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF1E293B) : Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.3), width: 1),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))
                              ]
                            ),
                            child: Text(
                              s['name'] as String, 
                              style: TextStyle(
                                fontSize: 10, 
                                fontWeight: FontWeight.w800, 
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                                letterSpacing: -0.2
                              ),
                              textAlign: TextAlign.center,
                            ),
                          )
                        ],
                      )
                    );
                  }),

                  ..._busMarkers,
                ],
              ),
            ],
          ),

          DraggableScrollableSheet(
            initialChildSize: 0.15,
            minChildSize: 0.15,
            maxChildSize: 0.5,
            builder: (context, scrollController) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20, offset: const Offset(0, -5))
                  ],
                ),
                child: ListView(
                  controller: scrollController,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    Center(
                      child: Container(
                        width: 40, height: 5,
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(color: Colors.grey.withOpacity(0.5), borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const Text('Campus Bus Schedule', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.arrow_forward_rounded, color: Colors.orange, size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('UP ROUTE', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Colors.orange, letterSpacing: 1.2)),
                              const Text('Towards Nalanda', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                              const SizedBox(height: 4),
                              const Text('RP/RK ➔ LLR ➔ MMM ➔ LBS ➔ PAN Loop ➔ BCR Hospital ➔ MT Hall ➔ Vikramshila ➔ Nalanda', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.orange.withOpacity(0.2)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('DEPARTURE RULE:', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.orange)),
                                    const SizedBox(height: 4),
                                    const Text('20 minutes early to each hour', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                                    const Divider(color: Colors.orange, thickness: 0.2, height: 16),
                                    const Text('Examples: 7:40 AM, 8:40 AM, 9:40 AM', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.orange)),
                                  ],
                                ),
                              )
                            ],
                          ),
                        )
                      ],
                    ),
                    const Divider(height: 32),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.arrow_back_rounded, color: Colors.blue, size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('DOWN ROUTE', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Colors.blue, letterSpacing: 1.2)),
                              const Text('Towards RP/RK', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                              const SizedBox(height: 4),
                              const Text('Nalanda ➔ Vikramshila ➔ MT Hall ➔ BCR Hospital ➔ PAN Loop ➔ LBS ➔ MMM ➔ LLR ➔ RP/RK', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.blue.withOpacity(0.2)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('DEPARTURE RULE:', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.blue)),
                                    const SizedBox(height: 4),
                                    const Text('15 minutes after each hour', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                                    const Divider(color: Colors.blue, thickness: 0.2, height: 16),
                                    const Text('Examples: 9:15 AM, 10:15 AM, 11:15 AM', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.blue)),
                                  ],
                                ),
                              )
                            ],
                          ),
                        )
                      ],
                    ),
                  ],
                ),
              );
            },
          ),

          if (_busMarkers.isEmpty)
            Positioned(
              top: 10,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.black87 : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 14, height: 14, 
                        child: CircularProgressIndicator(strokeWidth: 2)
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Locating active buses...',
                        style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
