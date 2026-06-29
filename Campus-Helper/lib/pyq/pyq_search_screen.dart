import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/index_service.dart';

class _PdfItem {
  final String year, exam, dept, subject, url;
  final String searchText;

  _PdfItem({
    required this.year,
    required this.exam,
    required this.dept,
    required this.subject,
    required this.url,
    required this.searchText,
  });
}

class PYQSearchScreen extends StatefulWidget {
  const PYQSearchScreen({super.key});

  @override
  State<PYQSearchScreen> createState() => _PYQSearchScreenState();
}

class _PYQSearchScreenState extends State<PYQSearchScreen> {
  List<_PdfItem> allPdfs = [];
  List<_PdfItem> filtered = [];
  bool loading = true;
  String currentFilter = "all"; 
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  String _normalize(String s) => s.toLowerCase().replaceAll(RegExp(r'[_\-]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  int _yearValue(String y) => int.tryParse(y.replaceAll(RegExp(r'\D'), '')) ?? 0;

  String _convertDriveLink(String url) {
    if (url.contains("drive.google.com/uc?id=")) {
      final fileId = url.split("id=")[1].split("&")[0];
      return "https://drive.google.com/file/d/$fileId/preview";
    }
    return url;
  }

  List<_PdfItem> _flattenIndex(Map<String, dynamic> data) {
    List<_PdfItem> out = [];
    data.forEach((year, exams) {
      if (exams is Map) {
        exams.forEach((exam, depts) {
          if (depts is Map) {
            depts.forEach((dept, keys) {
              if (keys is Map) {
                keys.forEach((key, subjectObj) {
                  if (subjectObj is Map && subjectObj['pdfs'] != null) {
                    List pdfs = subjectObj['pdfs'];
                    for (var pdf in pdfs) {
                      final String fileName = (pdf['type'] ?? "PDF").replaceAll("_", " ");
                      out.add(_PdfItem(
                        year: year, exam: exam, dept: dept, subject: fileName, url: pdf['url'] ?? "",
                        searchText: _normalize("$year $exam $dept $fileName"),
                      ));
                    }
                  }
                });
              }
            });
          }
        });
      }
    });
    return out..sort((a, b) => _yearValue(b.year).compareTo(_yearValue(a.year)));
  }

  Future<void> _loadData() async {
    try {
      final data = await IndexService.fetchIndex();
      allPdfs = _flattenIndex(data);
      filtered = allPdfs;
    } catch (e) {
      debugPrint("Error: $e");
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _applyFilters() {
    final searchQuery = _normalize(_searchController.text);
    setState(() {
      filtered = allPdfs;
      if (searchQuery.isNotEmpty) {
        filtered = filtered.where((p) => p.searchText.contains(searchQuery)).toList();
      }
      if (currentFilter != "all") {
        filtered = filtered.where((p) => p.exam.toLowerCase().contains(currentFilter)).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF020617) : const Color(0xFFF1F5F9),

      body: loading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1))) 
        : Column(
            children: [

              Container(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  border: Border(bottom: BorderSide(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05))),
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => _applyFilters(),
                      style: const TextStyle(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: "Search subject, year, or dept...",
                        prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF6366F1), size: 20),
                        suffixIcon: _searchController.text.isNotEmpty 
                          ? IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () { _searchController.clear(); _applyFilters(); }) 
                          : null,
                        filled: true,
                        fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _filterChip("All", "all"),
                        _filterChip("Mid Sem", "mid"),
                        _filterChip("End Sem", "end"),
                        const Spacer(),
                        Text("${filtered.length} items", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                      ],
                    ),
                  ],
                ),
              ),

              Expanded(
                child: filtered.isEmpty 
                  ? _buildEmptyState(isDark)
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                      itemCount: filtered.length,
                      itemBuilder: (context, i) => _buildResultCard(filtered[i], isDark),
                    ),
              ),
            ],
          ),
    );
  }

  Widget _filterChip(String label, String value) {
    bool active = currentFilter == value;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: active ? Colors.white : (isDark ? Colors.white70 : Colors.black54))),
        selected: active,
        onSelected: (val) { if(val) setState(() => currentFilter = value); _applyFilters(); },
        selectedColor: const Color(0xFF6366F1),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide.none),
        showCheckmark: false,
      ),
    );
  }

  Widget _buildResultCard(_PdfItem item, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [if(!isDark) BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () async {
              final uri = Uri.parse(_convertDriveLink(item.url));
              if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFEF4444).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFEF4444), size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.subject, 
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: -0.3)
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Flexible(child: _miniBadge(item.exam.replaceAll("_", " "), const Color(0xFF6366F1), isDark)),
                            Flexible(child: _miniBadge(item.year, const Color(0xFF10B981), isDark)),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                item.dept, 
                                textAlign: TextAlign.end,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right_rounded, color: Colors.grey, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniBadge(String text, Color color, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
      child: Text(
        text, 
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w900)
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 60, color: isDark ? Colors.white10 : Colors.black12),
          const SizedBox(height: 16),
          Text("No papers found", style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}