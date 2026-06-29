import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/index_service.dart';
import 'pyq_search_screen.dart';

class PYQScreen extends StatefulWidget {
  const PYQScreen({super.key});

  @override
  State<PYQScreen> createState() => _PYQScreenState();
}

class _PYQScreenState extends State<PYQScreen> {
  late Future<Map<String, dynamic>> indexFuture;
  bool _showSearch = true;

  @override
  void initState() {
    super.initState();
    indexFuture = IndexService.fetchIndex();
  }

  Future<void> _launchExternal(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Could not open the link")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF020617) : const Color(0xFFF1F5F9),
      body: SafeArea(
        bottom: false, 
        child: Column(
          children: [
            const SizedBox(height: 8), 

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                height: 42, 
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05)),
                ),
                child: Row(
                  children: [
                    _buildToggleButton("Search", true, isDark),
                    _buildToggleButton("Database", false, isDark),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8), 

            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _showSearch ? const PYQSearchScreen() : _buildDatabaseList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleButton(String title, bool isSearchTab, bool isDark) {
    final isActive = _showSearch == isSearchTab;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _showSearch = isSearchTab),
        child: Container(
          decoration: BoxDecoration(
            color: isActive 
                ? (isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9)) 
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13, 
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              color: isActive 
                  ? (isDark ? Colors.white : Colors.black87) 
                  : (isDark ? Colors.white54 : Colors.black45),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDatabaseList() {
    return FutureBuilder<Map<String, dynamic>>(
      future: indexFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)));
        }
        if (snapshot.hasError) {
          debugPrint('PYQ Error: ${snapshot.error}');
          return Center(child: Text("Error loading data: ${snapshot.error}"));
        }

        final data = snapshot.data ?? {};
        if (data.isEmpty) {
          return const Center(child: Text("No PYQ data available."));
        }

        final sortedYears = data.keys.toList()..sort((a, b) => b.compareTo(a));

        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100), 
          itemCount: sortedYears.length,
          itemBuilder: (context, index) {
            final year = sortedYears[index];
            final examsMap = data[year] is Map ? data[year] as Map : {};
            return _YearAccordion(year: year, exams: examsMap);
          },
        );
      },
    );
  }
}

class _YearAccordion extends StatelessWidget {
  final String year;
  final Map exams;

  const _YearAccordion({required this.year, required this.exams});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.03)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: const Icon(Icons.folder_rounded, color: Color(0xFF6366F1)),
          title: Text("Year $year", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          children: exams.entries.map((e) => _ExamAccordion(examName: e.key.toString(), departments: e.value)).toList(),
        ),
      ),
    );
  }
}

class _ExamAccordion extends StatelessWidget {
  final String examName;
  final dynamic departments;

  const _ExamAccordion({required this.examName, required this.departments});

  @override
  Widget build(BuildContext context) {
    if (departments is! Map) return const SizedBox();

    final deptMap = departments as Map;
    return ExpansionTile(
      title: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Text(
          examName.replaceAll("_", " "), 
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF6366F1))
        ),
      ),
      children: deptMap.entries.map((e) => _DeptAccordion(deptName: e.key.toString(), subjects: e.value)).toList(),
    );
  }
}

class _DeptAccordion extends StatelessWidget {
  final String deptName;
  final dynamic subjects;

  const _DeptAccordion({required this.deptName, required this.subjects});

  @override
  Widget build(BuildContext context) {
    if (subjects is! Map) return const SizedBox();

    final subMap = subjects as Map;
    return ExpansionTile(
      title: Padding(
        padding: const EdgeInsets.only(left: 24),
        child: Text(deptName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ),
      children: subMap.entries.map((e) => _SubjectAccordion(subName: e.key.toString(), data: e.value)).toList(),
    );
  }
}

class _SubjectAccordion extends StatelessWidget {
  final String subName;
  final dynamic data;

  const _SubjectAccordion({required this.subName, required this.data});

  @override
  Widget build(BuildContext context) {
    if (data is! Map) return const SizedBox();

    final List pdfs = data['pdfs'] is List ? data['pdfs'] : [];

    if (pdfs.isEmpty) return const SizedBox();

    return ExpansionTile(
      title: Padding(
        padding: const EdgeInsets.only(left: 36),
        child: Text(subName, style: const TextStyle(fontSize: 12, color: Colors.blueGrey, fontWeight: FontWeight.w500)),
      ),
      children: pdfs.map((pdf) {
        if (pdf is Map) {
          return _FileTile(title: pdf['type']?.toString() ?? 'Document', url: pdf['url']?.toString());
        }
        return const SizedBox();
      }).toList(),
    );
  }
}

class _FileTile extends StatelessWidget {
  final String title;
  final String? url;

  const _FileTile({required this.title, this.url});

  Future<void> _launchPaper(BuildContext context, String? url) async {
    if (url == null || url.isEmpty) return;

    String processedUrl = url;
    if (url.contains("drive.google.com/uc?id=")) {
      final fileId = url.split("id=")[1].split("&")[0];
      processedUrl = "https://drive.google.com/file/d/$fileId/preview";
    }

    final uri = Uri.parse(processedUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Could not open the document")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.fromLTRB(40, 4, 20, 8),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.03) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        onTap: () => _launchPaper(context, url),
        dense: true,
        leading: const Icon(Icons.picture_as_pdf_rounded, color: Colors.redAccent, size: 18),
        title: Text(title.replaceAll("_", " "), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.download_rounded, size: 16, color: Colors.grey),
      ),
    );
  }
}