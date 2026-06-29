import 'package:flutter/material.dart';
import 'department_text_data.dart';
import 'department_json_data.dart';
import 'career_data.dart';
import 'placement_stats_screen.dart';
import 'josaa_rank_dashboard.dart';
import 'package:url_launcher/url_launcher.dart';
import 'models/rank_data.dart';

class DepartmentInfoScreen extends StatefulWidget {
  const DepartmentInfoScreen({super.key});

  @override
  State<DepartmentInfoScreen> createState() => _DepartmentInfoScreenState();
}

class _DepartmentInfoScreenState extends State<DepartmentInfoScreen> {
  String _searchQuery = '';
  late List<String> _departmentNames;

  String _normalizeName(String name) {
    final mapping = {
      'Agricultural and Food Engineering': 'Agriculture & Food Engineering',
      'Architecture and Regional Planning': 'Architecture & Regional Planning',
      'Computer Science and Engineering': 'Computer Science & Engineering',
      'Electronics and Electrical Communication Engg.': 'Electronics & Electrical Communication Engineering',
      'Geology and Geophysics': 'Geology & Geophysics',
      'Humanities and Social Sciences': 'Humanities & Social Sciences',
      'Industrial and Systems Engineering': 'Industrial & Systems Engineering',
      'Metallurgical and Materials Engineering': 'Metallurgical & Materials Engineering',
      'Ocean Engg and Naval Architecture': 'Ocean Engineering & Naval Architecture',
    };
    return mapping[name] ?? name;
  }

  @override
  void initState() {
    super.initState();
    final Set<String> normalizedSet = {};
    for (var key in departmentTextData.keys) normalizedSet.add(_normalizeName(key));
    for (var key in deptJsonData.keys) normalizedSet.add(_normalizeName(key));
    final names = normalizedSet.toList();
    names.sort();
    _departmentNames = names;
  }

  @override
  Widget build(BuildContext context) {
    final filteredNames = _departmentNames
        .where((name) => name.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Search departments...',
                prefixIcon: const Icon(Icons.search, size: 20),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Theme.of(context).brightness == Brightness.dark 
                    ? Colors.white.withOpacity(0.05) 
                    : Colors.grey.shade100,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              itemCount: filteredNames.length + 2,
              itemBuilder: (context, index) {
                if (index == 0) return _buildGlobalAnalyticsCard(context, isDark);
                if (index == 1) return _buildCampusOverview(context);

                final name = filteredNames[index - 2];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _DepartmentTile(name: name),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlobalAnalyticsCard(BuildContext context, bool isDark) {
    if (_searchQuery.isNotEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark 
            ? [const Color(0xFF1E293B), const Color(0xFF0F172A)] 
            : [const Color(0xFF6366F1), const Color(0xFF4F46E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF6366F1)).withOpacity(0.2),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(MaterialPageRoute(builder: (context) => const JosaaRankDashboard()));
          },
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.analytics_rounded, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 20),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'JoSAA Rankings Dashboard',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Global admission analytics for all departments (2024-2025)',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white54, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCampusOverview(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final years = ['2025-26', '2024-25', '2023-24', '2022-23'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Campus Overview', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Yearly Comparison of all Departments', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      Text('Source: Awaaz (IIT Kharagpur)', style: TextStyle(fontSize: 9, color: Colors.orange, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(MaterialPageRoute(builder: (context) => const PlacementStatsScreen()));
                    },
                    icon: const Icon(Icons.fullscreen_rounded, size: 16),
                    label: const Text('Detailed Comparison', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(
          height: 220,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              ...years.map((year) => _buildComparisonCard(context, 'Internships', year, internData, Colors.blue, isDark)),
              ...years.map((year) => _buildComparisonCard(context, 'Placements', year, fullTimePlacementData, Colors.teal, isDark)),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildComparisonCard(BuildContext context, String type, String year, List<Map<String, dynamic>> data, Color color, bool isDark) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.85,
      margin: const EdgeInsets.only(right: 16, bottom: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B).withOpacity(0.4) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade100),
        boxShadow: [
          if (!isDark) BoxShadow(color: color.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$type $year', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: Text(color == Colors.blue ? 'INTERN' : 'PLACE', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: color, letterSpacing: 0.5)),
              ),
            ],
          ),
          const Spacer(),
          SizedBox(height: 120, child: ComparativeChart(data: data, yearKey: year, color: color, isDark: isDark)),
        ],
      ),
    );
  }
}

String _getJsonKey(String name) {
  final mapping = {
    'Agriculture & Food Engineering': 'Agricultural and Food Engineering',
    'Architecture & Regional Planning': 'Architecture and Regional Planning',
    'Computer Science & Engineering': 'Computer Science and Engineering',
    'Electronics & Electrical Communication Engineering': 'Electronics and Electrical Communication Engg.',
    'Geology & Geophysics': 'Geology and Geophysics',
    'Humanities & Social Sciences': 'Humanities and Social Sciences',
    'Industrial & Systems Engineering': 'Industrial and Systems Engineering',
    'Metallurgical & Materials Engineering': 'Metallurgical and Materials Engineering',
    'Ocean Engineering & Naval Architecture': 'Ocean Engg and Naval Architecture',
  };
  return mapping[name] ?? name;
}

class _DepartmentTile extends StatelessWidget {
  final String name;
  const _DepartmentTile({required this.name});

  static const _emojiMap = {
    'Aerospace Engineering': '🚀',
    'Agriculture & Food Engineering': '🚜',
    'Architecture & Regional Planning': '🏛️',
    'Artificial Intelligence': '🤖',
    'Bioscience & Biotechnology': '🧬',
    'Chemical Engineering': '🧪',
    'Chemistry': '⚗️',
    'Civil Engineering': '🏗️',
    'Computer Science & Engineering': '💻',
    'Electrical Engineering': '⚡',
    'Electronics & Electrical Communication Engineering': '📡',
    'Geology & Geophysics': '🌋',
    'Humanities & Social Sciences': '🎭',
    'Industrial & Systems Engineering': '📈',
    'Mathematics': '📐',
    'Mechanical Engineering': '⚙️',
    'Metallurgical & Materials Engineering': '⚒️',
    'Mining Engineering': '⛏️',
    'Ocean Engineering & Naval Architecture': '🚢',
    'Physics': '⚛️',
  };

  static const _aestheticColors = [
    Color(0xFF6366F1), Color(0xFFF43F5E), Color(0xFF10B981), Color(0xFFF59E0B),
    Color(0xFF8B5CF6), Color(0xFF06B6D4), Color(0xFFF97316), Color(0xFFEC4899),
  ];

  Color _getStableColor(String text) {
    final hash = text.codeUnits.fold(0, (prev, element) => prev + element);
    return _aestheticColors[hash % _aestheticColors.length];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = _getStableColor(name);
    final emoji = _emojiMap[name] ?? '🏫';
    final String jsonKey = _getJsonKey(name);
    final hasExtendedData = deptJsonData.containsKey(jsonKey) || deptJsonData.containsKey(name);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B).withOpacity(0.4) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100),
        boxShadow: [if (!isDark) BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(MaterialPageRoute(builder: (context) => DepartmentDetailScreen(departmentName: name)));
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 52, height: 52,
                  decoration: BoxDecoration(color: accentColor.withOpacity(0.12), borderRadius: BorderRadius.circular(16)),
                  alignment: Alignment.center,
                  child: Text(emoji, style: const TextStyle(fontSize: 24)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: isDark ? Colors.white.withOpacity(0.9) : Colors.black87)),
                      if (hasExtendedData)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Container(width: 6, height: 6, decoration: BoxDecoration(color: accentColor, shape: BoxShape.circle)),
                              const SizedBox(width: 6),
                              Text('Detailed info available', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: isDark ? Colors.white38 : Colors.black38)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded, size: 14, color: isDark ? Colors.white24 : Colors.grey.shade300),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DepartmentDetailScreen extends StatefulWidget {
  final String departmentName;
  const DepartmentDetailScreen({super.key, required this.departmentName});

  @override
  State<DepartmentDetailScreen> createState() => _DepartmentDetailScreenState();
}

class _DepartmentDetailScreenState extends State<DepartmentDetailScreen> {
  String selectedYear = '2025';
  String selectedCategory = 'OPEN';
  String selectedGender = 'Neutral';
  bool isRanksLoaded = false;

  @override
  void initState() {
    super.initState();
    _initRanks();
  }

  Future<void> _initRanks() async {
    await RankDataManager.loadRanks();
    if (mounted) {
      setState(() {
        isRanksLoaded = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final String jsonKey = _getJsonKey(widget.departmentName);
    final jsonData = deptJsonData[jsonKey];
    final textData = departmentTextData[widget.departmentName];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.departmentName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (jsonData != null && jsonData['hod'] != null) _buildHodCard(context, jsonData['hod'], isDark),
            _buildRankingSection(context, widget.departmentName, isDark),
            _buildCareerStatsSection(context, widget.departmentName, isDark),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (jsonData != null && jsonData['about'] != null) ...[
                    const SizedBox(height: 16),
                    _buildQuickFacts(jsonData['about']),
                  ],
                  if (textData != null) ...[
                    const SizedBox(height: 24),
                    _buildSectionTitle('Overview'),
                    const SizedBox(height: 8),
                    Text(textData, style: const TextStyle(height: 1.5, fontSize: 15, color: Colors.grey)),
                  ],
                  if (jsonData != null) ...[
                    if (jsonData['about']?['courses_offered'] != null && (jsonData['about']['courses_offered'] as List).isNotEmpty) ...[
                      const SizedBox(height: 24), _buildSectionTitle('Courses Offered'),
                      const SizedBox(height: 8), ... (jsonData['about']['courses_offered'] as List).map((c) => _buildBulletPoint(c)),
                    ],
                    if (jsonData['about']?['area_of_research'] != null && (jsonData['about']['area_of_research'] as List).isNotEmpty) ...[
                      const SizedBox(height: 24), _buildSectionTitle('Research Areas'),
                      const SizedBox(height: 12),
                      Wrap(spacing: 8, runSpacing: 8, children: (jsonData['about']['area_of_research'] as List).map((r) => _buildChip(r, isDark)).toList()),
                    ],
                    if (jsonData['about']?['list_of_facilites'] != null && (jsonData['about']['list_of_facilites'] as List).isNotEmpty) ...[
                      const SizedBox(height: 24), _buildSectionTitle('Facilities & Labs'),
                      const SizedBox(height: 8), ... (jsonData['about']['list_of_facilites'] as List).map((f) => _buildBulletPoint(f)),
                    ],
                    if (jsonData['achievenment']?['list_of_all_achievents'] != null && (jsonData['achievenment']['list_of_all_achievents'] as List).isNotEmpty) ...[
                      const SizedBox(height: 24), _buildSectionTitle('Achievements'),
                      const SizedBox(height: 12), ... (jsonData['achievenment']['list_of_all_achievents'] as List).map((a) => _buildAchievementItem(a, isDark)),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRankingSection(BuildContext context, String name, bool isDark) {
    if (!isRanksLoaded) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final allRanks = RankDataManager.getRanksForDepartment(name, selectedYear);
    if (allRanks.isEmpty) return const SizedBox.shrink();

    final categories = allRanks.map((e) => e.category).toSet().toList()..sort();
    final filteredRanks = allRanks.where((r) => 
      r.category == selectedCategory && 
      r.gender == selectedGender
    ).toList();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B).withOpacity(0.3) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.military_tech_rounded, color: Colors.orange.shade400, size: 20),
              const SizedBox(width: 8),
              const Text('JoSAA Admission Ranks', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const Spacer(),
              _buildModernDropdown(
                value: selectedYear,
                items: ['2025', '2024'],
                onChanged: (v) => setState(() => selectedYear = v!),
                isDark: isDark,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('Gender', selectedGender, ['Neutral', 'Female'], (v) => setState(() => selectedGender = v), isDark),
                const SizedBox(width: 8),
                _buildFilterChip('Category', selectedCategory, categories, (v) => setState(() => selectedCategory = v), isDark),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (filteredRanks.isEmpty)
             const Center(child: Text('No data for selected filters', style: TextStyle(fontSize: 12, color: Colors.grey)))
          else
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: DataTable(
                  horizontalMargin: 12,
                  columnSpacing: 10,
                  headingRowHeight: 40,
                  dataRowMinHeight: 40,
                  dataRowMaxHeight: 50,
                  headingRowColor: WidgetStateProperty.all(isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50),
                  columns: const [
                    DataColumn(label: Text('Degree', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Opening', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Closing', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                  ],
                  rows: filteredRanks.map((r) => DataRow(
                    cells: [
                      DataCell(Text(r.degree, style: const TextStyle(fontSize: 10))),
                      DataCell(Text(r.open, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blue))),
                      DataCell(Text(r.close, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.teal))),
                    ],
                  )).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildModernDropdown({required String value, required List<String> items, required ValueChanged<String?> onChanged, required bool isDark}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)))).toList(),
          onChanged: onChanged,
          iconSize: 18,
          isDense: true,
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String current, List<String> options, ValueChanged<String> onSelected, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.03) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, right: 4),
            child: Text('$label:', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: options.contains(current) ? current : options.first,
              items: options.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)))).toList(),
              onChanged: (v) => onSelected(v!),
              iconSize: 14,
              isDense: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHodCard(BuildContext context, dynamic hod, bool isDark) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      margin: const EdgeInsets.all(16), padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: isDark ? [primary.withOpacity(0.2), primary.withOpacity(0.05)] : [primary.withOpacity(0.1), primary.withOpacity(0.02)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24), border: Border.all(color: primary.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(radius: 30, backgroundColor: primary.withOpacity(0.2), child: Icon(Icons.person_rounded, size: 30, color: primary)),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Head of Department', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: Colors.grey)),
                const SizedBox(height: 4),
                Text(hod['name'] ?? 'N/A', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              ])),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              if (hod['email'] != null) Expanded(child: _buildContactButton(icon: Icons.email_outlined, label: 'Email', onTap: () => launchUrl(Uri.parse('mailto:${hod['email']}')))),
              if (hod['email'] != null && hod['mob'] != null) const SizedBox(width: 12),
              if (hod['mob'] != null) Expanded(child: _buildContactButton(icon: Icons.phone_outlined, label: 'Call', onTap: () => launchUrl(Uri.parse('tel:${hod['mob']}')))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContactButton({required IconData icon, required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white24)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, size: 18), const SizedBox(width: 8), Text(label, style: const TextStyle(fontWeight: FontWeight.bold))]),
      ),
    );
  }

  Widget _buildQuickFacts(dynamic about) {
    return Container(
      padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.grey.withOpacity(0.05), borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          if (about['year_of_estab'] != null) _buildFactItem(Icons.event_note_rounded, 'Established', about['year_of_estab']),
          if (about['year_of_estab'] != null && about['number_of_students_in_each_programme'] != null)
            Container(width: 1, height: 40, color: Colors.grey.withOpacity(0.1), margin: const EdgeInsets.symmetric(horizontal: 16)),
          if (about['number_of_students_in_each_programme'] != null && about['number_of_students_in_each_programme'].toString().isNotEmpty)
             Expanded(child: _buildFactItem(Icons.people_outline_rounded, 'Students', about['number_of_students_in_each_programme'])),
        ],
      ),
    );
  }

  Widget _buildFactItem(IconData icon, String label, String value) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Icon(icon, size: 14, color: Colors.grey), const SizedBox(width: 4), Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold))]),
        const SizedBox(height: 4), Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
      ]);
  }

  Widget _buildCareerStatsSection(BuildContext context, String name, bool isDark) {
    final mapping = {
      'Chemical Engineering': 'Chemical', 'Computer Science & Engineering': 'Computer Science', 'Electrical Engineering': 'Electrical',
      'Electronics & Electrical Communication Engineering': 'Electronics', 'Humanities & Social Sciences': 'Humanities', 'Industrial & Systems Engineering': 'Industrial',
      'Mathematics': 'Maths & Computing', 'Mechanical Engineering': 'Mechanical', 'Metallurgical & Materials Engineering': 'Metallurgical', 'Mining Engineering': 'Mining',
    };
    final careerDeptName = mapping[name];
    if (careerDeptName == null) return const SizedBox.shrink();
    final internRow = internData.firstWhere((r) => r['department'] == careerDeptName, orElse: () => {});
    final placeRow = fullTimePlacementData.firstWhere((r) => r['department'] == careerDeptName, orElse: () => {});
    if (internRow.isEmpty && placeRow.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: isDark ? const Color(0xFF1E293B).withOpacity(0.3) : Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade100)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Icon(Icons.trending_up_rounded, color: Theme.of(context).colorScheme.primary, size: 20), const SizedBox(width: 8), const Text('Career Trends', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))]),
          const SizedBox(height: 20),
          if (internRow.isNotEmpty) CareerTrendChart(title: 'Internship Offers', data: internRow, isDark: isDark, color: Colors.blue),
          if (internRow.isNotEmpty && placeRow.isNotEmpty) const SizedBox(height: 20),
          if (placeRow.isNotEmpty) CareerTrendChart(title: 'Full-Time Placements', data: placeRow, isDark: isDark, color: Colors.teal),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) { return Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 0.5)); }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(padding: EdgeInsets.only(top: 8), child: Icon(Icons.circle, size: 6, color: Colors.grey)),
          const SizedBox(width: 12), Expanded(child: Text(text, style: const TextStyle(fontSize: 14, color: Colors.grey, height: 1.4))),
        ]),
    );
  }

  Widget _buildChip(String label, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100, borderRadius: BorderRadius.circular(20), border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200)),
      child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
    );
  }

  Widget _buildAchievementItem(String text, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: isDark ? const Color(0xFF1E293B) : Colors.amber.withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.amber.withOpacity(0.1))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.workspace_premium_rounded, size: 20, color: Colors.amber), const SizedBox(width: 12), Expanded(child: Text(text, style: const TextStyle(fontSize: 14, height: 1.4))),
        ]),
    );
  }
}

class CareerTrendChart extends StatelessWidget {
  final String title; final Map<String, dynamic> data; final bool isDark; final Color color;
  const CareerTrendChart({super.key, required this.title, required this.data, required this.isDark, required this.color});

  @override
  Widget build(BuildContext context) {
    final years = ['2025-26', '2024-25', '2023-24', '2022-23'];
    final counts = years.map((y) => (data[y] as num?)?.toDouble() ?? 0.0).toList();
    final maxCount = counts.reduce((a, b) => a > b ? a : b);
    final displayMax = maxCount == 0 ? 100.0 : maxCount * 1.2;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey)),
        const SizedBox(height: 16),
        SizedBox(height: 100, child: Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: List.generate(years.length, (index) {
              final value = counts[index]; final year = years[index];
              return Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Text(value.toInt().toString(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
                    const SizedBox(height: 4),
                    Flexible(child: Container(width: 24, decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [color.withOpacity(0.8), color.withOpacity(0.4)]), borderRadius: const BorderRadius.vertical(top: Radius.circular(5))), child: FractionallySizedBox(heightFactor: value / displayMax, child: Container()))),
                    const SizedBox(height: 8), Text(year.substring(2), style: const TextStyle(fontSize: 9, color: Colors.grey)),
                  ]));
            }))),
      ]);
  }
}
