import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/discussion_service.dart';
import 'discussion_detail_screen.dart';
import '../main.dart';
import '../utils/url_util.dart';
import '../utils/image_preview_screen.dart';

class AdminDiscussionScreen extends StatefulWidget {
  const AdminDiscussionScreen({super.key});

  @override
  State<AdminDiscussionScreen> createState() => _AdminDiscussionScreenState();
}

class _AdminDiscussionScreenState extends State<AdminDiscussionScreen> {
  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = true;
  String _activeCategory = "All";
  final String _adminEmail = "admin@campus.edu";
  final String _adminUsername = "System Admin";

  final List<String> _categories = [
    "All", "General", "Ask KGP", "Lost & Found", "Funpost", "KGP News", "Academic", "Food", "Event", "Opportunity"
  ];

  @override
  void initState() {
    super.initState();
    _fetchPosts();
  }

  Future<void> _fetchPosts() async {
    setState(() => _isLoading = true);
    try {
      final posts = await DiscussionService.getPosts();
      setState(() {
        _posts = posts;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final filteredPosts = _activeCategory == "All" 
        ? _posts 
        : _posts.where((p) => p["category"] == _activeCategory).toList();

    return RefreshIndicator(
      onRefresh: _fetchPosts,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildAppBar("Community Hub", isDark),
          _buildCategoryFilter(isDark),
          _isLoading && _posts.isEmpty
              ? const SliverFillRemaining(child: Center(child: CircularProgressIndicator(color: Color(0xFF6366F1))))
              : filteredPosts.isEmpty
                  ? const SliverFillRemaining(child: Center(child: Text("No discussions found in this category")))
                  : SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) => _buildDiscussionCard(filteredPosts[i], isDark),
                        childCount: filteredPosts.length,
                      ),
                    ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  Widget _buildAppBar(String title, bool isDark) {
    return SliverAppBar(
      floating: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 28, color: isDark ? Colors.white : Colors.black, letterSpacing: -1)),
      actions: [
        IconButton(
          onPressed: () {
            adminThemeNotifier.value = isDark ? ThemeMode.light : ThemeMode.dark;
          },
          icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded, color: isDark ? Colors.orangeAccent : const Color(0xFF6366F1)),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildCategoryFilter(bool isDark) {
    return SliverToBoxAdapter(
      child: Container(
        height: 40,
        margin: const EdgeInsets.symmetric(vertical: 12),
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: _categories.length,
          itemBuilder: (ctx, i) {
            final isSelected = _activeCategory == _categories[i];
            return GestureDetector(
              onTap: () => setState(() => _activeCategory = _categories[i]),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF6366F1) : (isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade200),
                  borderRadius: BorderRadius.circular(20),
                ),
                alignment: Alignment.center,
                child: Text(_categories[i], style: TextStyle(color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black54), fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, fontSize: 13)),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDiscussionCard(Map<String, dynamic> post, bool isDark) {
    final upvotes = post["upvotes"] ?? 0;
    final downvotes = post["downvotes"] ?? 0;
    final score = upvotes - downvotes;
    final hasImage = post["imageUrl"] != null && post["imageUrl"].toString().isNotEmpty;

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DiscussionDetailScreen(post: post, adminEmail: _adminEmail, adminUsername: _adminUsername, onUpdate: _fetchPosts))),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(radius: 14, backgroundColor: const Color(0xFF6366F1).withOpacity(0.1), child: Text((post["author"] ?? "A")[0].toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF6366F1)))),
                const SizedBox(width: 8),
                Text("u/${post["author"]}", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? Colors.white : Colors.black87)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFF6366F1).withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                  child: Text(post["category"] ?? "General", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF6366F1))),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(post["title"] ?? "No Title", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, height: 1.2)),
            if (hasImage) ...[
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ImagePreviewScreen(imageUrl: post["imageUrl"], heroTag: "post_${post["_id"]}"))),
                child: Hero(
                  tag: "post_${post["_id"]}",
                  child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(post["imageUrl"], height: 200, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_,__,___) => const SizedBox.shrink())),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(post["description"] ?? "", maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: isDark ? Colors.white70 : Colors.black54, height: 1.5)),
            if (post["linkUrl"] != null && post["linkUrl"].toString().isNotEmpty) ...[
              const SizedBox(height: 10),
              InkWell(
                onTap: () => UrlUtil.launchURL(post["linkUrl"]),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: const Color(0xFF6366F1).withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.2))),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.link_rounded, size: 14, color: Color(0xFF6366F1)),
                      const SizedBox(width: 6),
                      Flexible(child: Text(post["linkUrl"], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF6366F1)))),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                _buildAction(Icons.arrow_upward_rounded, score.toString(), Colors.orange, isDark),
                const SizedBox(width: 16),
                Builder(
                  builder: (context) {
                    int total = 0;
                    final comments = post["comments"] as List? ?? [];

                    final activeComments = comments.where((c) => c["isDeleted"] != true).toList();
                    total += activeComments.length;
                    for (var c in activeComments) {
                      final replies = c["replies"] as List? ?? [];

                      total += replies.where((r) => r["isDeleted"] != true).length;
                    }
                    return _buildAction(Icons.chat_bubble_outline_rounded, total.toString(), Colors.blue, isDark);
                  },
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                  onPressed: () => _handleDelete(post["_id"]),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAction(IconData icon, String label, Color color, bool isDark) {
    return Row(
      children: [
        Icon(icon, size: 18, color: isDark ? Colors.white38 : Colors.black38),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isDark ? Colors.white38 : Colors.black38)),
      ],
    );
  }

  Future<void> _handleDelete(String postId) async {
    final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text("Master Delete"), content: const Text("Remove this post permanently for everyone?"), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Delete", style: TextStyle(color: Colors.redAccent)))]));
    if (confirm == true) {
      await DiscussionService.adminDeletePost(postId);
      _fetchPosts();
    }
  }
}
