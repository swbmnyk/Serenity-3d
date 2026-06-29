import 'package:flutter/material.dart';
import 'career_data.dart';

class PlacementStatsScreen extends StatelessWidget {
  const PlacementStatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final years = ['2025-26', '2024-25', '2023-24', '2022-23'];

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF020617) : const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Campus Placement Stats', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Detailed year-wise comparison across all departments for internships and placements.',
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
                SizedBox(height: 8),
                Text(
                  'Note: All internship and placement data is sourced from Awaaz (IIT Kharagpur).',
                  style: TextStyle(fontSize: 11, color: Colors.orange, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),

          _buildSectionHeader('Internship Comparisons'),
          const SizedBox(height: 12),
          ...years.map((year) => _buildStatBlock(context, 'Internships', year, internData, Colors.blue, isDark)),

          const SizedBox(height: 32),
          _buildSectionHeader('Placement Comparisons'),
          const SizedBox(height: 12),
          ...years.map((year) => _buildStatBlock(context, 'Placements', year, fullTimePlacementData, Colors.teal, isDark)),

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title.toUpperCase(),
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: Colors.grey),
    );
  }

  Widget _buildStatBlock(BuildContext context, String type, String year, List<Map<String, dynamic>> data, Color color, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B).withOpacity(0.4) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade100),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: color.withOpacity(0.05),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('$type ($year)', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              Icon(Icons.bar_chart_rounded, size: 18, color: color.withOpacity(0.5)),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 140,
            child: ComparativeChart(data: data, yearKey: year, color: color, isDark: isDark),
          ),
        ],
      ),
    );
  }
}

class ComparativeChart extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  final String yearKey;
  final Color color;
  final bool isDark;

  const ComparativeChart({
    super.key,
    required this.data,
    required this.yearKey,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final values = data.map((d) => (d[yearKey] as num).toDouble()).toList();
    final maxVal = values.reduce((a, b) => a > b ? a : b);
    final displayMax = maxVal == 0 ? 100.0 : maxVal * 1.1;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(data.length, (index) {
        final deptCode = data[index]['code'] ?? '??';
        final val = (data[index][yearKey] as num).toDouble();
        final ratio = val / displayMax;

        return Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (val > 0)
                FittedBox(
                  child: Text(
                    val.toInt().toString(),
                    style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black54),
                  ),
                ),
              const SizedBox(height: 4),
              Flexible(
                child: Container(
                  width: 16,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [color.withOpacity(0.8), color.withOpacity(0.4)],
                    ),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                  ),
                  child: FractionallySizedBox(heightFactor: ratio.isNaN ? 0 : ratio, child: Container()),
                ),
              ),
              const SizedBox(height: 6),
              RotatedBox(
                quarterTurns: 3,
                child: Text(deptCode, style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.grey)),
              ),
            ],
          ),
        );
      }),
    );
  }
}
