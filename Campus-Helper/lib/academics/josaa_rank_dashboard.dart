import 'package:flutter/material.dart';
import 'models/rank_data.dart';

class JosaaRankDashboard extends StatefulWidget {
  const JosaaRankDashboard({super.key});

  @override
  State<JosaaRankDashboard> createState() => _JosaaRankDashboardState();
}

class _JosaaRankDashboardState extends State<JosaaRankDashboard> {
  String selectedYear = '2025';
  String selectedCategory = 'ALL';
  String selectedDepartment = 'ALL';
  String selectedGender = 'ALL';
  String searchQuery = '';
  bool isLoaded = false;
  List<RankEntry> allRanks = [];
  List<String> categories = ['ALL'];
  List<String> departments = ['ALL'];

  final double _colWidthProgram = 240;
  final double _colWidthCat = 100;
  final double _colWidthGender = 120;
  final double _colWidthRank = 80;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await RankDataManager.loadRanks();
    _updateFilters();
    if (mounted) {
      setState(() {
        isLoaded = true;
      });
    }
  }

  void _updateFilters() {
    categories = ['ALL', ...RankDataManager.getUniqueCategories(selectedYear)];
    departments = ['ALL', ...RankDataManager.getUniqueDepartments(selectedYear)];
    allRanks = RankDataManager.getAllRanks(selectedYear);
  }

  List<RankEntry> _getFilteredRanks() {
    return allRanks.where((r) {
      final matchesDept = selectedDepartment == 'ALL' || r.branch == selectedDepartment;
      final matchesCat = selectedCategory == 'ALL' || r.category == selectedCategory;
      final matchesGender = selectedGender == 'ALL' || r.gender == selectedGender;
      final matchesSearch = searchQuery.isEmpty || r.branch.toLowerCase().contains(searchQuery.toLowerCase());
      return matchesDept && matchesCat && matchesGender && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = _getFilteredRanks();
    final tableWidth = _colWidthProgram + _colWidthCat + _colWidthGender + (_colWidthRank * 2);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('JoSAA Rankings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('Global Admission Dashboard', style: TextStyle(fontSize: 10, color: Colors.grey)),
          ],
        ),
        elevation: 0,
        backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      ),
      body: !isLoaded 
        ? const Center(child: CircularProgressIndicator())
        : Column(
            children: [
              _buildFilterHeader(isDark),
              Expanded(
                child: filtered.isEmpty
                  ? const Center(child: Text('No matching records found', style: TextStyle(color: Colors.grey)))
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: tableWidth,
                        child: Column(
                          children: [
                            _buildTableHeader(isDark),
                            Expanded(
                              child: ListView.builder(
                                itemCount: filtered.length,
                                itemBuilder: (context, index) {
                                  return _buildTableRow(filtered[index], index, isDark);
                                },
                              ),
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

  Widget _buildFilterHeader(bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        border: Border(bottom: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade200)),
      ),
      child: Column(
        children: [
          TextField(
            onChanged: (v) => setState(() => searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Filter by branch...',
              prefixIcon: const Icon(Icons.search, size: 20),
              filled: true,
              fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterDropdown('Year', selectedYear, ['2025', '2024'], (v) {
                        setState(() {
                          selectedYear = v!;
                          _updateFilters();
                        });
                      }, isDark),
                      const SizedBox(width: 8),
                      _buildFilterDropdown('Category', selectedCategory, categories, (v) => setState(() => selectedCategory = v!), isDark),
                      const SizedBox(width: 8),
                      _buildFilterDropdown('Gender', selectedGender, ['ALL', 'Neutral', 'Female'], (v) => setState(() => selectedGender = v!), isDark),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: _buildFilterDropdown('Department', selectedDepartment, departments, (v) => setState(() => selectedDepartment = v!), isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterDropdown(String label, String value, List<String> options, ValueChanged<String?> onChanged, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: options.contains(value) ? value : options.first,
              items: options.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)))).toList(),
              onChanged: onChanged,
              iconSize: 14,
              isDense: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader(bool isDark) {
    final headerColor = isDark ? const Color(0xFF1E293B) : const Color(0xFF545B64);
    return Container(
      color: headerColor,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          _headerCell('Academic Program Name', _colWidthProgram),
          _headerCell('Seat Type', _colWidthCat),
          _headerCell('Gender', _colWidthGender),
          _headerCell('Opening', _colWidthRank),
          _headerCell('Closing', _colWidthRank),
        ],
      ),
    );
  }

  Widget _headerCell(String label, double width) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
      ),
    );
  }

  Widget _buildTableRow(RankEntry rank, int index, bool isDark) {
    final bool isEven = index % 2 == 0;
    final rowColor = isDark 
      ? (isEven ? Colors.transparent : Colors.white.withOpacity(0.02))
      : (isEven ? Colors.white : const Color(0xFFF9FAFB));

    return Container(
      color: rowColor,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          _dataCell('${rank.branch} (${rank.degree})', _colWidthProgram, isDark, bold: true),
          _dataCell(rank.category, _colWidthCat, isDark),
          _dataCell(rank.gender, _colWidthGender, isDark),
          _dataCell(rank.open, _colWidthRank, isDark, color: Colors.blue.shade600),
          _dataCell(rank.close, _colWidthRank, isDark, color: Colors.teal.shade600),
        ],
      ),
    );
  }

  Widget _dataCell(String value, double width, bool isDark, {bool bold = false, Color? color}) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Text(
        value,
        style: TextStyle(
          fontSize: 11,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          color: color ?? (isDark ? Colors.white70 : Colors.black87),
        ),
      ),
    );
  }
}
