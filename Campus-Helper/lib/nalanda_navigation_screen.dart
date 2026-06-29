import 'package:flutter/material.dart';

class NalandaGraph {
  final Map<String, Offset> nodes;
  final Map<String, List<String>> adjacency = {};

  NalandaGraph(this.nodes);

  void addEdge(String u, String v) {
    adjacency.putIfAbsent(u, () => []).add(v);
    adjacency.putIfAbsent(v, () => []).add(u);
  }

  List<String> findPath(String start, String end) {
    if (!nodes.containsKey(start) || !nodes.containsKey(end)) return [];

    var distances = <String, double>{};
    var previous = <String, String?>{};
    var unvisited = nodes.keys.toSet();

    for (var node in nodes.keys) {
      distances[node] = double.infinity;
      previous[node] = null;
    }
    distances[start] = 0;

    while (unvisited.isNotEmpty) {
      String current = unvisited.reduce((a, b) => distances[a]! < distances[b]! ? a : b);
      if (distances[current] == double.infinity || current == end) break;
      unvisited.remove(current);

      for (var neighbor in adjacency[current] ?? []) {
        double dx = nodes[current]!.dx - nodes[neighbor]!.dx;
        double dy = nodes[current]!.dy - nodes[neighbor]!.dy;
        double weight = (dx * dx) + (dy * dy); 

        double alt = distances[current]! + weight;
        if (alt < distances[neighbor]!) {
          distances[neighbor] = alt;
          previous[neighbor] = current;
        }
      }
    }

    List<String> path = [];
    String? step = end;
    while (step != null) {
      path.insert(0, step);
      step = previous[step];
    }
    return path;
  }
}

class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key});

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  final TextEditingController _startController = TextEditingController();
  final TextEditingController _endController = TextEditingController();

  late NalandaGraph _graph;
  List<String> _computedPath = [];
  bool _isSameFloor = true; 
  String _floorMessage = "";
  List<String> _nearestStairs = [];
  String _startLabel = "";
  String _endLabel = "";

  String? _startError;
  String? _endError;

  final TransformationController _transformationController = TransformationController();
  double _mapScale = 1.0;

  final double mapWidth = 1000;
  final double mapHeight = 1450;

  @override
  void initState() {
    super.initState();
    _setupGraph();
    _transformationController.addListener(() {
      if (mounted) {
        setState(() {
          _mapScale = _transformationController.value.getMaxScaleOnAxis();
        });
      }
    });

    _startController.addListener(_updateNavigation);
    _endController.addListener(_updateNavigation);
  }

  void _updateNavigation() {
    String? startNode = _parseLocation(_startController.text);
    String? endNode = _parseLocation(_endController.text);

    int startFloor = _getFloor(_startController.text);
    int endFloor = _getFloor(_endController.text);

    setState(() {
      _floorMessage = "";
      _nearestStairs = [];
      _computedPath = [];
      _startError = null;
      _endError = null;

      if (_startController.text.isNotEmpty && startNode == null) {
        _startError = "Not a room yet";
      } else if (startNode != null && !_isValidFloor(startFloor)) {
        _startError = "Floor 1-4 only";
      }

      if (_endController.text.isNotEmpty && endNode == null) {
        _endError = "Not a room yet";
      } else if (endNode != null && !_isValidFloor(endFloor)) {
        _endError = "Floor 1-4 only";
      }

      _startLabel = startNode != null ? _startController.text.toUpperCase() : "";
      _endLabel = endNode != null ? _endController.text.toUpperCase() : "";

      if (startNode != null || endNode != null) {
        if (startNode != null && endNode != null && _isValidFloor(startFloor) && _isValidFloor(endFloor)) {

           _isSameFloor = (startFloor == endFloor);
           if (!_isSameFloor) {
              int diff = (endFloor - startFloor).abs();
              String dir = endFloor > startFloor ? "UP" : "DOWN";
              _floorMessage = "You need to go $diff ${diff == 1 ? 'floor' : 'floors'} $dir";
              _nearestStairs = _getNearestVerticalNodes(startNode);
           }

           List<String> rawPath = _graph.findPath(startNode, endNode);
           bool pathHasStair = rawPath.any((n) => n.startsWith('S_') || n == 'ADMIN');

           if (!_isSameFloor && !pathHasStair) {
              String primaryStair = _nearestStairs.isNotEmpty ? _nearestStairs.first : 'S_C_TOP';
              List<String> toStair = _graph.findPath(startNode, primaryStair);
              List<String> fromStair = _graph.findPath(primaryStair, endNode);
              _computedPath = [...toStair, ...fromStair.skip(1)];
           } else {
              _computedPath = rawPath;
              if (!_isSameFloor) {
                _nearestStairs = rawPath.where((n) => n.startsWith('S_') || n == 'ADMIN').toList();
                if (_nearestStairs.length < 2) {
                   var extras = _getNearestVerticalNodes(startNode);
                   for (var ex in extras) {
                     if (!_nearestStairs.contains(ex)) _nearestStairs.add(ex);
                     if (_nearestStairs.length >= 2) break;
                   }
                }
              }
           }
        } else if (startNode != null) {
          _computedPath = [startNode];
        } else if (endNode != null) {
          _computedPath = [endNode];
        }
      }
    });
  }

  void _setupGraph() {
    Map<String, Offset> nodeData = {

      'S_TL_FAR': const Offset(0.12, 0.130), 
      'NR1': const Offset(0.26, 0.130),      
      'S_TL_MID': const Offset(0.395, 0.130), 
      'NC1': const Offset(0.525, 0.130),      
      'W_T': const Offset(0.685, 0.130),      

      'NC2': const Offset(0.685, 0.28),       
      'S_C_TOP': const Offset(0.685, 0.41),   
      'ADMIN': const Offset(0.685, 0.48),     
      'S_C_BOT': const Offset(0.685, 0.55),   
      'NC3': const Offset(0.685, 0.66),       
      'W_B': const Offset(0.685, 0.860),      

      'S_BL_FAR': const Offset(0.12, 0.860),  
      'NR2': const Offset(0.26, 0.860),       
      'S_BL_MID': const Offset(0.395, 0.860),  
      'NC4': const Offset(0.525, 0.860),       
    };

    _graph = NalandaGraph(nodeData);

    _graph.addEdge('S_TL_FAR', 'NR1');
    _graph.addEdge('NR1', 'S_TL_MID');
    _graph.addEdge('S_TL_MID', 'NC1');
    _graph.addEdge('NC1', 'W_T');

    _graph.addEdge('W_T', 'NC2');
    _graph.addEdge('NC2', 'S_C_TOP');
    _graph.addEdge('S_C_TOP', 'ADMIN');
    _graph.addEdge('ADMIN', 'S_C_BOT');
    _graph.addEdge('S_C_BOT', 'NC3');
    _graph.addEdge('NC3', 'W_B');

    _graph.addEdge('S_BL_FAR', 'NR2');
    _graph.addEdge('NR2', 'S_BL_MID');
    _graph.addEdge('S_BL_MID', 'NC4');
    _graph.addEdge('NC4', 'W_B');
  }

  String? _parseLocation(String input) {
    String clean = input.toUpperCase().replaceAll(' ', '').replaceAll('_', '');
    if (clean.isEmpty) return null;

    if (clean.contains('ADMIN')) return 'ADMIN';
    if (clean.contains('TOPWASH') || clean.contains('TOPBATH') || clean == 'WT') return 'W_T';
    if (clean.contains('BOTWASH') || clean.contains('BOTBATH') || clean.contains('BOTTOM') || clean == 'WB') return 'W_B';

    final match = RegExp(r'^(NR|NC)(\d)(\d)\d$').firstMatch(clean);
    if (match != null) {
      String prefix = match.group(1)!; 
      String blockDigit = match.group(3)!; 

      if (prefix == 'NR') {
        if (blockDigit == '1') return 'NR1'; 
        if (blockDigit == '2') return 'NR2'; 
      } else if (prefix == 'NC') {
        if (blockDigit == '1') return 'NC1'; 
        if (blockDigit == '2') return 'NC2'; 
        if (blockDigit == '3') return 'NC3'; 
        if (blockDigit == '4') return 'NC4'; 
      }
    }
    return null;
  }

  int _getFloor(String input) {
    String clean = input.toUpperCase().replaceAll(' ', '');

    final match = RegExp(r'^(NR|NC)(\d)\d\d$').firstMatch(clean);
    if (match != null) {
      int floor = int.parse(match.group(2)!);
      return floor;
    }
    return 1; 
  }

  bool _isValidFloor(int floor) {
    return floor >= 1 && floor <= 4;
  }

  List<String> _getNearestVerticalNodes(String startNode) {
    List<MapEntry<String, double>> distances = [];
    for (String n in _graph.nodes.keys) {
      if (n.startsWith('S_') || n == 'ADMIN') { 
        double dx = _graph.nodes[n]!.dx - _graph.nodes[startNode]!.dx;
        double dy = _graph.nodes[n]!.dy - _graph.nodes[startNode]!.dy;
        distances.add(MapEntry(n, dx*dx + dy*dy));
      }
    }

    distances.sort((a, b) => a.value.compareTo(b.value));
    return distances.take(2).map((e) => e.key).toList();
  }

  void _onNavigate() {

    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF020617) : const Color(0xFFF1F5F9),
      resizeToAvoidBottomInset: false, 
      appBar: AppBar(
        title: const Text('Nalanda Navigation', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: Column(
        children: [
          _buildInputHeader(isDark),
          _buildInstructionsPanel(isDark), 
          Expanded(
            child: InteractiveViewer(
              transformationController: _transformationController,
              panEnabled: true,
              clipBehavior: Clip.hardEdge, 
              minScale: 0.1,
              maxScale: 6.0,
              boundaryMargin: const EdgeInsets.all(500), 
              child: Center(
                child: SizedBox(
                  width: mapWidth,
                  height: mapHeight,
                  child: Stack(
                    children: [
                      Image.asset(
                        'assets/images/nalanda.png', 
                        width: mapWidth, 
                        height: mapHeight, 
                        fit: BoxFit.fill
                      ),

                      if (_computedPath.isNotEmpty)
                        CustomPaint(
                          size: Size(mapWidth, mapHeight),
                          painter: PathPainter(
                            pathNodes: _computedPath,
                            nodeData: _graph.nodes,
                            isSameFloor: _isSameFloor,
                            nearestStairs: _nearestStairs,
                            startLabel: _startLabel,
                            endLabel: _endLabel,
                            scale: _mapScale,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputHeader(bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      color: isDark ? const Color(0xFF020617) : const Color(0xFFF1F5F9),
      child: Row(
        children: [
          _buildSearchField(
            controller: _startController, 
            hint: "Start", 
            isDark: isDark,
            error: _startError,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Icon(Icons.arrow_forward_rounded, color: Colors.grey, size: 20),
          ),
          _buildSearchField(
            controller: _endController, 
            hint: "End", 
            isDark: isDark, 
            isEnd: true,
            error: _endError,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField({
    required TextEditingController controller, 
    required String hint, 
    required bool isDark, 
    bool isEnd = false,
    String? error,
  }) {
    return Expanded(
      child: TextField(
        controller: controller, 
        textInputAction: isEnd ? TextInputAction.done : TextInputAction.next,
        onSubmitted: (_) => isEnd ? _onNavigate() : null,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          errorText: error,
          errorStyle: const TextStyle(fontSize: 10, height: 0.8),
          filled: true,
          fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          suffixIcon: PopupMenuButton<String>(
            icon: const Icon(Icons.arrow_drop_down_circle_rounded, color: Colors.grey),
            tooltip: 'Quick Select',
            onSelected: (val) {
              controller.text = val;
              if (isEnd) _onNavigate();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'Admin', child: Text('Admin Block')),
              PopupMenuItem(value: 'Top Washroom', child: Text('Top Washroom (WT)')),
              PopupMenuItem(value: 'Bottom Washroom', child: Text('Bottom Washroom (WB)')),
              PopupMenuDivider(),
              PopupMenuItem(value: 'NR 111', child: Text('Example: NR 111')),
              PopupMenuItem(value: 'NC 322', child: Text('Example: NC 322')),
            ],
          ),
        )
      )
    );
  }

  Widget _buildInstructionsPanel(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        border: Border.symmetric(horizontal: BorderSide(color: isDark ? Colors.white10 : Colors.black12)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _LegendDot(color: const Color(0xFF10B981), label: 'Start', isDark: isDark),
              _LegendDot(color: const Color(0xFFEF4444), label: 'Destination', isDark: isDark),
              _LegendDot(color: const Color(0xFFF59E0B), label: 'Stairs/Lift', isDark: isDark),
            ],
          ),
          if (_floorMessage.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF6366F1).withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.info_outline_rounded, color: Color(0xFF6366F1), size: 18),
                  const SizedBox(width: 8),
                  Text(
                    _floorMessage,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: isDark ? const Color(0xFF818CF8) : const Color(0xFF4338CA),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final bool isDark;

  const _LegendDot({required this.color, required this.label, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2), 
            boxShadow: [
              BoxShadow(color: color.withOpacity(0.4), blurRadius: 4, offset: const Offset(0, 2)),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white70 : Colors.black87,
          ),
        ),
      ],
    );
  }
}

class PathPainter extends CustomPainter {
  final List<String> pathNodes;
  final Map<String, Offset> nodeData;
  final bool isSameFloor;
  final List<String> nearestStairs;
  final String startLabel;
  final String endLabel;
  final double scale;

  PathPainter({
    required this.pathNodes, 
    required this.nodeData, 
    required this.isSameFloor,
    required this.nearestStairs,
    required this.startLabel,
    required this.endLabel,
    required this.scale,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (pathNodes.isEmpty) return;

    final linePaint = Paint()
      ..color = const Color(0xFF6366F1).withOpacity(0.8)
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final path = Path();
    Offset startPoint = nodeData[pathNodes.first]!;
    path.moveTo(startPoint.dx * size.width, startPoint.dy * size.height);

    for (int i = 1; i < pathNodes.length; i++) {
      Offset point = nodeData[pathNodes[i]]!;
      path.lineTo(point.dx * size.width, point.dy * size.height);
    }
    canvas.drawPath(path, linePaint);

    final Map<String, Set<String>> nodeRoles = {};

    if (pathNodes.isNotEmpty) {
      nodeRoles.putIfAbsent(pathNodes.first, () => {}).add('START');
      nodeRoles.putIfAbsent(pathNodes.last, () => {}).add('END');
    }

    if (!isSameFloor) {
      for (var stairId in nearestStairs) {
        nodeRoles.putIfAbsent(stairId, () => {}).add('VERTICAL');
      }

      for (var node in pathNodes) {
        if (node.startsWith('S_') || node == 'ADMIN') {
          nodeRoles.putIfAbsent(node, () => {}).add('VERTICAL');
        }
      }
    }

    nodeRoles.forEach((nodeId, roles) {
      Offset point = nodeData[nodeId]!;
      _drawCompositeMarker(canvas, size, point, roles);

      Offset labelOffset;
      if (point.dy <= 0.15) {
        labelOffset = const Offset(0, -1); 
      } else if (point.dy >= 0.80) {
        labelOffset = const Offset(0, 1);  
      } else if (point.dx >= 0.60) {
        labelOffset = const Offset(1, 0);  
      } else {
        labelOffset = const Offset(0, -1); 
      }

      if (roles.contains('START')) {
        _drawTextLabel(canvas, size, point, startLabel, const Color(0xFF10B981), offsetDir: labelOffset, isMain: true);
      }
      if (roles.contains('END')) {

        Offset endOffset = labelOffset;
        if (roles.contains('START')) {

          endOffset = labelOffset.dy == -1 ? const Offset(0, 1) : const Offset(0, -1);
        }
        _drawTextLabel(canvas, size, point, endLabel, const Color(0xFFEF4444), offsetDir: endOffset, isMain: true);
      }
      if (roles.contains('VERTICAL')) {

        Offset vertOffset;

        if (point.dy <= 0.15) {
          vertOffset = const Offset(0, 1); 
        } else if (point.dy >= 0.8) {
          vertOffset = const Offset(0, -1); 
        } else if (point.dx >= 0.6) {
          vertOffset = const Offset(-1, 0); 
        } else {
          vertOffset = const Offset(0, 1); 
        }

        if (roles.contains('START') || roles.contains('END')) {

           if (labelOffset.dx == vertOffset.dx && labelOffset.dy == vertOffset.dy) {
              vertOffset = (vertOffset.dx != 0) ? Offset(vertOffset.dx, 1) : Offset(1, vertOffset.dy);
           }
        }
        String label = nodeId == 'ADMIN' ? 'LIFT' : 'STAIRS';
        _drawTextLabel(canvas, size, point, label, const Color(0xFFF59E0B), offsetDir: vertOffset, isMain: false);
      }
    });
  }

  void _drawCompositeMarker(Canvas canvas, Size size, Offset point, Set<String> roles) {
    final center = Offset(point.dx * size.width, point.dy * size.height);

    if (roles.contains('END')) {
      canvas.drawCircle(center, 14, Paint()..color = const Color(0xFFEF4444));
    }

    if (roles.contains('VERTICAL')) {
      double radius = roles.contains('END') ? 10.0 : 14.0;
      canvas.drawCircle(center, radius, Paint()..color = const Color(0xFFF59E0B));
    }

    if (roles.contains('START')) {
      double radius = (roles.contains('END') || roles.contains('VERTICAL')) ? 7.0 : 14.0;
      canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF10B981));
    }

    canvas.drawCircle(center, 4, Paint()..color = Colors.white);
  }

  void _drawTextLabel(Canvas canvas, Size size, Offset point, String text, Color color, {required Offset offsetDir, required bool isMain}) {
    if (text.isEmpty) return;

    final double displayFontSize = (isMain ? 15 : 12) / scale;
    final double padding = (isMain ? 8 : 4) / scale;
    final double borderRadius = 8 / scale;
    final double gap = 30 / scale;

    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: Colors.white, fontSize: displayFontSize, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();

    double horizontalGap = (offsetDir.dx != 0) ? 45 / scale : gap;
    double verticalGap = (offsetDir.dy != 0) ? 35 / scale : gap;

    double centerX = point.dx * size.width + (offsetDir.dx * horizontalGap);
    double centerY = point.dy * size.height + (offsetDir.dy * verticalGap);

    final rect = Rect.fromCenter(
      center: Offset(centerX, centerY),
      width: textPainter.width + (padding * 2),
      height: textPainter.height + padding,
    );

    canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(borderRadius)), Paint()..color = color);
    textPainter.paint(canvas, Offset(centerX - textPainter.width / 2, centerY - textPainter.height / 2));
  }

  @override
  bool shouldRepaint(covariant PathPainter oldDelegate) {
    return oldDelegate.pathNodes != pathNodes || 
           oldDelegate.isSameFloor != isSameFloor ||
           oldDelegate.nearestStairs != nearestStairs ||
           oldDelegate.startLabel != startLabel ||
           oldDelegate.endLabel != endLabel ||
           oldDelegate.scale != scale;
  }
}