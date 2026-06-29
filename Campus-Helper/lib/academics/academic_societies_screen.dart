import 'package:flutter/material.dart';
import '../utils/url_util.dart'; 
import 'models/society_model.dart';
import 'society_database.dart';

class AcademicSocietiesScreen extends StatefulWidget {
  const AcademicSocietiesScreen({super.key});

  @override
  State<AcademicSocietiesScreen> createState() => _AcademicSocietiesScreenState();
}

class _AcademicSocietiesScreenState extends State<AcademicSocietiesScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Society> _filteredSocieties = societiesDatabase;

  void _filterSocieties(String query) {
    setState(() {
      _filteredSocieties = societiesDatabase
          .where((s) => s.name.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  Color _getSocietyColor(String name) {
    final List<Color> colors = [
      const Color(0xFF6366F1), 
      const Color(0xFF10B981), 
      const Color(0xFFF59E0B), 
      const Color(0xFFEC4899), 
      const Color(0xFF3B82F6), 
      const Color(0xFF8B5CF6), 
      const Color(0xFFF43F5E), 
    ];
    return colors[name.length % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: _filterSocieties,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: "Search Societies...",
                prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF6366F1)),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                suffixIcon: _searchController.text.isNotEmpty 
                  ? IconButton(icon: const Icon(Icons.close_rounded, size: 18), onPressed: () { _searchController.clear(); _filterSocieties(""); })
                  : null,
              ),
            ),
          ),
        ),

        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            physics: const BouncingScrollPhysics(),
            itemCount: _filteredSocieties.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 0.95,
            ),
            itemBuilder: (context, index) {
              final society = _filteredSocieties[index];
              final accentColor = _getSocietyColor(society.name);

              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Card(
                  elevation: 0,
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                    side: BorderSide(
                      color: isDark ? Colors.white10 : Colors.grey.shade100,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => _showSocietyDetails(context, society, accentColor),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: accentColor.withOpacity(0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.groups_rounded, size: 28, color: accentColor),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            society.name,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, letterSpacing: -0.2),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Society Hub",
                            style: TextStyle(fontSize: 10, color: isDark ? Colors.white38 : Colors.black38, fontWeight: FontWeight.bold),
                          )
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showSocietyDetails(BuildContext context, Society society, Color accentColor) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (_) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: accentColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                        child: Icon(Icons.groups_rounded, color: accentColor),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(society.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                      ),
                    ],
                  ),
                  const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Divider(color: Colors.black12)),

                  if (society.website != null || society.wikiUrl != null || society.instagramUrl != null) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (society.website != null) 
                          _linkChip("Website", Icons.language, const Color(0xFF6366F1), society.website!),
                        if (society.wikiUrl != null) 
                          _linkChip("KGP Wiki", Icons.menu_book_rounded, const Color(0xFFF59E0B), society.wikiUrl!),
                        if (society.instagramUrl != null) 
                          _linkChip("Instagram", Icons.camera_alt_rounded, const Color(0xFFE1306C), society.instagramUrl!),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],

                  Text("Overview", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: accentColor, letterSpacing: 1.1)),
                  const SizedBox(height: 12),
                  Text(
                    society.description,
                    style: TextStyle(fontSize: 15, height: 1.6, color: isDark ? Colors.white70 : Colors.black87),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _linkChip(String label, IconData icon, Color color, String url) {
    return InkWell(
      onTap: () => UrlUtil.launchURL(url),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}