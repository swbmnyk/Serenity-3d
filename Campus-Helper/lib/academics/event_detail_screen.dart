import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class EventDetailScreen extends StatelessWidget {
  final Map<String, dynamic> event;

  const EventDetailScreen({super.key, required this.event});

  Future<void> _launchExternal(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.close_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: Center(
            child: InteractiveViewer(
              clipBehavior: Clip.none,
              child: Image.network(imageUrl, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final List links = event['links'] as List? ?? [];

    String? posterUrl;
    try {
      final posterLink = links.firstWhere((l) => l['isImage'] == true, orElse: () => null);
      posterUrl = posterLink?['url'];
    } catch (_) {}

    final actionLinks = links.where((l) => l['isImage'] != true).toList();

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF020617) : const Color(0xFFF8FAFC),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [

          SliverAppBar(
            expandedHeight: posterUrl != null ? 400 : 120,
            pinned: true,
            stretch: true,
            elevation: 0,
            backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              style: IconButton.styleFrom(
                backgroundColor: posterUrl != null ? Colors.black26 : Colors.transparent,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [StretchMode.zoomBackground, StretchMode.blurBackground],
              background: posterUrl != null 
                ? GestureDetector(
                    onTap: () => _showFullScreenImage(context, posterUrl!),
                    child: Image.network(posterUrl, fit: BoxFit.cover),
                  )
                : Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [const Color(0xFF6366F1), const Color(0xFF4F46E5).withOpacity(0.8)],
                      ),
                    ),
                    child: const Center(child: Icon(Icons.celebration_rounded, size: 64, color: Colors.white24)),
                  ),
            ),
          ),

          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF020617) : const Color(0xFFF8FAFC),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Text(
                    event['title'] ?? 'Untitled Event',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 26, letterSpacing: -0.5),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded, size: 14, color: Color(0xFF6366F1)),
                      const SizedBox(width: 8),
                      Text(
                        event['date'] ?? 'TBA',
                        style: const TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  if (event['description'] != null && event['description'].toString().isNotEmpty) ...[
                    const Text(
                      "ABOUT THIS EVENT",
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.5, color: Colors.grey),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      event['description'],
                      style: TextStyle(
                        fontSize: 16, 
                        height: 1.6, 
                        color: isDark ? Colors.white70 : Colors.black87,
                      ),
                    ),
                  ],

                  const SizedBox(height: 40),

                  if (actionLinks.isNotEmpty) ...[
                    const Text(
                      "REGISTRATION & LINKS",
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.5, color: Colors.grey),
                    ),
                    const SizedBox(height: 16),
                    ...actionLinks.map((link) => _buildActionButton(link, isDark)),
                  ],

                  const SizedBox(height: 60),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(Map<String, dynamic> link, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _launchExternal(link['url'] ?? ''),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.2)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.link_rounded, color: Color(0xFF6366F1), size: 18),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  link['label'] ?? 'Open Link',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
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
