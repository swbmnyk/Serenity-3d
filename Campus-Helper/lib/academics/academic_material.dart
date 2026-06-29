import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AcademicMaterialScreen extends StatefulWidget {
  const AcademicMaterialScreen({super.key});

  @override
  State<AcademicMaterialScreen> createState() => _AcademicMaterialScreenState();
}

class _AcademicMaterialScreenState extends State<AcademicMaterialScreen> {

  String _selectedTab = '1st';

  final List<String> _tabs = ['1st', '2nd', '3rd', '4th', '5th', 'Extras'];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [

          Container(
            height: 65,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF020617) : const Color(0xFFF1F5F9),
              border: Border(bottom: BorderSide(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05))),
            ),
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              children: _tabs.map((tab) {
                final isSelected = _selectedTab == tab;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(
                      tab == 'Extras' ? tab : '$tab Yr',
                      style: TextStyle(
                        fontWeight: FontWeight.w900, 
                        fontSize: 12,
                        color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: const Color(0xFF6366F1), 
                    backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                    showCheckmark: false, 
                    side: BorderSide(color: isSelected ? Colors.transparent : Colors.indigo.withOpacity(0.2)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    onSelected: (bool selected) {
                      if (selected) setState(() => _selectedTab = tab);
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),

              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _buildCurrentView(), 
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentView() {
    switch (_selectedTab) {
      case '1st':
        return Column(
          key: const ValueKey('1st'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader("1st Year Subjects", Icons.school_rounded, Colors.orange),
            _buildBentoGrid(_all1stYearSubs, crossAxisCount: 2, aspectRatio: 2.1),
          ],
        );
      case '2nd':
        return Container(key: const ValueKey('2nd'), child: _buildYearBlock("2nd Year Departments", "2nd", Colors.indigo, showNotice: true));
      case '3rd':
        return Container(key: const ValueKey('3rd'), child: _buildYearBlock("3rd Year Departments", "3rd", Colors.teal, showNotice: true));
      case '4th':
        return Container(key: const ValueKey('4th'), child: _buildYearBlock("4th Year Departments", "4th", Colors.pink, showNotice: true));
      case '5th':
        return Container(key: const ValueKey('5th'), child: _buildYearBlock("5th Year Departments", "5th", Colors.amber, showNotice: true));
      case 'Extras':
        return Column(
          key: const ValueKey('Extras'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader("Additional Resources", Icons.library_add_check_rounded, Colors.purple),
            _buildBentoGrid(_additionalLinks, crossAxisCount: 2, aspectRatio: 2.1),
          ],
        );
      default:
        return const SizedBox();
    }
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, left: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Text(title.toUpperCase(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
        ],
      ),
    );
  }

  Widget _buildYearBlock(String title, String yearCode, Color themeColor, {bool showNotice = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(title, Icons.account_tree_rounded, themeColor),
        if (showNotice) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: themeColor.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: themeColor.withOpacity(0.1)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 16, color: themeColor.withOpacity(0.8)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Materials for this year have not been added yet.",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: themeColor.withOpacity(0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _allDepartments.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.2,
          ),
          itemBuilder: (context, index) {
            return _CompactDeptTile(
              label: _allDepartments[index], 
              url: 'https://drive.google.com/drive/folders/$yearCode/${_allDepartments[index]}', 
              color: themeColor,
              isPlaceholder: showNotice,
            );
          },
        ),
      ],
    );
  }

  Widget _buildBentoGrid(List<Map<String, String>> items, {required int crossAxisCount, required double aspectRatio}) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: aspectRatio,
      ),
      itemBuilder: (context, index) {
        return _BentoCard(title: items[index]['name']!, url: items[index]['url']!);
      },
    );
  }

  static const _all1stYearSubs = [
    { "name": "Advanced Calculus", "url": "https://drive.google.com/drive/folders/1wczXxtHqKqaSBAXR8uMZiOj0ylgC_vhS" },
    { "name": "Basic Electronics", "url": "https://drive.google.com/drive/folders/1toMUZorKxVK0iOVzb4K2UGUTm_omUdYX" },
    { "name": "Basic EC LAB", "url": "https://drive.google.com/drive/folders/1GtZZQI4A3Ebv_PJmk2GRoDA2N9hrhdaj" },
    { "name": "BEM (Basic Mechanics)", "url": "https://drive.google.com/drive/folders/1Y-zQunvTVTxtw9PY9LId9q_g92CYXEsg" },
    { "name": "Chemistry", "url": "https://drive.google.com/drive/folders/1wB0gx6TfoQQmpBhbhKFC1fxlF-bRnZI_" },
    { "name": "Chemistry Lab", "url": "https://drive.google.com/drive/folders/1C1CqViWo_bSO_7Z3fCpJhiUKRXylKnJ9" },
    { "name": "Engineering Drawing", "url": "https://drive.google.com/drive/folders/1kfNAHoy4uO71-f5I2PaQsLTeMTQFIFkS" },
    { "name": "ET (Elec Technology)", "url": "https://drive.google.com/drive/folders/1zES0nDsLATGSk3edM6v3m-DBzXHuMaYn" },
    { "name": "Linear Algebra", "url": "https://drive.google.com/drive/folders/1g6Lth9sHQDjcMoAyYexgY09ylEYSFazG" },
    { "name": "PDS (Prog & DS)", "url": "https://drive.google.com/drive/folders/1NjsksDntfzB4Ug_hQbUEoosdd77j0___" },
    { "name": "PDS LAB", "url": "https://drive.google.com/drive/folders/1YQGFlH5eHa5IskqMZ8TxnE3PHl_jyG1C" },
    { "name": "POW (Physics of Waves)", "url": "https://drive.google.com/drive/folders/1hlY3dhDHq128Jq0_ydY-2PxA-3DSQxSp" },
    { "name": "PhysLab", "url": "https://drive.google.com/drive/folders/1hlY3dhDHq128Jq0_ydY-2PxA-3DSQxSp" }
  ];

  static const _allDepartments = [
    'IM', 'AE', 'AG', 'AR', 'BT', 'CH', 'CY', 'CE', 'CS', 'EE', 
    'EC', 'GG', 'HS', 'IE', 'MA', 'ME', 'MT', 'MI', 'NA', 'PH'
  ];

  static const _additionalLinks = [
    {'name': 'Interdisciplinary', 'url': 'https://drive.google.com/'},
    {'name': 'Breadth Electives', 'url': 'https://drive.google.com/'},
    {'name': 'HSS Electives', 'url': 'https://drive.google.com/'},
    {'name': 'Minor Courses', 'url': 'https://drive.google.com/'},
  ];
}

class _BentoCard extends StatelessWidget {
  final String title, url;
  const _BentoCard({required this.title, required this.url});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: () => _openLink(url),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.indigo.withOpacity(0.1)),
        ),
        child: Row(
          children: [
            Icon(Icons.folder_copy_rounded, size: 18, color: Colors.indigo.withOpacity(0.7)),
            const SizedBox(width: 10),
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12), overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}

class _CompactDeptTile extends StatelessWidget {
  final String label, url;
  final Color color;
  final bool isPlaceholder;
  const _CompactDeptTile({required this.label, required this.url, required this.color, this.isPlaceholder = false});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: () {
        if (isPlaceholder) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Study materials for $label are not yet available."),
              duration: const Duration(seconds: 2),
              backgroundColor: color,
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 120),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        } else {
          _openLink(url);
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(isPlaceholder ? 0.05 : 0.15)),
        ),
        child: Center(
          child: Opacity(
            opacity: isPlaceholder ? 0.4 : 1.0,
            child: Text(label, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: isDark ? Colors.white70 : color)),
          ),
        ),
      ),
    );
  }
}

Future<void> _openLink(String url) async {
  final uri = Uri.parse(url);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}