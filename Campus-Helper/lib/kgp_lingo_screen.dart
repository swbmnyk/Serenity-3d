import 'package:flutter/material.dart';
import 'kgp_lingo_data.dart'; 

class KgpLingoScreen extends StatefulWidget {
  const KgpLingoScreen({super.key});

  @override
  State<KgpLingoScreen> createState() => _KgpLingoScreenState();
}

class _KgpLingoScreenState extends State<KgpLingoScreen> {
  List<Map<String, String>> _foundWords = [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _foundWords = kgpLingoData;
  }

  void _runFilter(String enteredKeyword) {
    List<Map<String, String>> results = [];
    if (enteredKeyword.isEmpty) {
      results = kgpLingoData;
    } else {
      results = kgpLingoData
          .where((item) =>
              (item["word"]?.toLowerCase().contains(enteredKeyword.toLowerCase()) ?? false) ||
              (item["meaning"]?.toLowerCase().contains(enteredKeyword.toLowerCase()) ?? false))
          .toList();
    }
    setState(() {
      _foundWords = results;
    });
  }

  Color _getAccent(String word) {
    final List<Color> palette = [
      const Color(0xFF6366F1), 
      const Color(0xFF10B981), 
      const Color(0xFFF59E0B), 
      const Color(0xFFEC4899), 
      const Color(0xFF3B82F6), 
    ];
    return palette[word.length % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: TextField(
            controller: _searchController,
            onChanged: _runFilter,
            style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search 100+ KGP Lingo...',
              prefixIcon: Icon(Icons.search_rounded, color: isDark ? const Color(0xFF6366F1) : Colors.indigo, size: 20),
              suffixIcon: _searchController.text.isNotEmpty 
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18), 
                    onPressed: () { _searchController.clear(); _runFilter(''); }
                  ) 
                : null,
              filled: true,
              fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: isDark ? BorderSide.none : BorderSide(color: Colors.grey.shade200),
              ),
            ),
          ),
        ),

        Expanded(
          child: _foundWords.isEmpty
              ? _buildEmptyState(isDark)
              : ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: _foundWords.length,
                  itemBuilder: (context, index) {
                    final word = _foundWords[index]['word'] ?? "";
                    final meaning = _foundWords[index]['meaning'] ?? "";
                    final color = _getAccent(word);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          if (!isDark) 
                            BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: IntrinsicHeight(
                          child: Row(
                            children: [

                              Container(width: 4, color: color),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        word,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900, 
                                          fontSize: 16,
                                          color: isDark ? Colors.white : Colors.black87,
                                          letterSpacing: -0.2
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        meaning,
                                        style: TextStyle(
                                          fontSize: 13,
                                          height: 1.4,
                                          color: isDark ? Colors.white60 : Colors.black54,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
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

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.sentiment_dissatisfied_rounded, size: 40, color: isDark ? Colors.white24 : Colors.black12),
          const SizedBox(height: 12),
          Text("No Lingo Found", style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}