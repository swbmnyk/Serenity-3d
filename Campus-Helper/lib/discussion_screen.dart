import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'services/discussion_service.dart';
import 'discussion_detail_screen.dart';
import 'auth_provider.dart';
import 'auth_screen.dart';
import 'utils/time_util.dart';
import 'utils/image_preview_screen.dart';

import 'profile_screen.dart';
import 'settings_sheet.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'services/imgur_service.dart';
import 'services/notification_service.dart';
import 'notification_screen.dart';
import 'username_dialog.dart';
import 'dm_inbox_screen.dart';
import 'services/chat_service.dart';
import 'unread_provider.dart';

class DiscussionScreen extends StatefulWidget {
  const DiscussionScreen({super.key});

  @override
  State<DiscussionScreen> createState() => _DiscussionScreenState();
}

class _DiscussionScreenState extends State<DiscussionScreen> {
  List<Map<String, dynamic>> _allPosts = [];
  List<Map<String, dynamic>> _filteredPosts = [];
  bool _isLoading = true;
  String _sortBy = "New"; 

  String _filterCategory = "All"; 
  String _searchQuery = "";
  Timer? _refreshTimer;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchPosts();
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (t) => _fetchPosts(silent: true));
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchPosts({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);
    try {
      final posts = await DiscussionService.getPosts();
      if (mounted) {
        setState(() {
          _allPosts = posts;
          _applyFiltersAndSort();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _applyFiltersAndSort() {
    List<Map<String, dynamic>> temp = List.from(_allPosts);

    if (_searchQuery.isNotEmpty) {
      temp = temp.where((p) {
        final title = (p["title"] ?? "").toString().toLowerCase();
        final desc = (p["description"] ?? "").toString().toLowerCase();
        return title.contains(_searchQuery.toLowerCase()) || desc.contains(_searchQuery.toLowerCase());
      }).toList();
    }

    if (_filterCategory != "All") {
      temp = temp.where((p) => (p["category"] ?? "General") == _filterCategory).toList();
    }

    if (_sortBy == "New") {
      temp.sort((a, b) => b["createdAt"].compareTo(a["createdAt"]));
    } else if (_sortBy == "Old") {
      temp.sort((a, b) => a["createdAt"].compareTo(b["createdAt"]));
    } else if (_sortBy == "Top") {
      temp.sort((a, b) {
        int scoreA = (a["upvotes"] ?? 0) - (a["downvotes"] ?? 0);
        int scoreB = (b["upvotes"] ?? 0) - (b["downvotes"] ?? 0);
        return scoreB.compareTo(scoreA);
      });
    } else if (_sortBy == "Controversial") {
      temp.sort((a, b) {
        int upA = a["upvotes"] ?? 0;
        int downA = a["downvotes"] ?? 0;
        int totalA = upA + downA;
        double ratioA = totalA == 0 ? 0 : (upA < downA ? upA : downA) / (upA > downA ? upA : downA);
        double scoreA = totalA * ratioA;

        int upB = b["upvotes"] ?? 0;
        int downB = b["downvotes"] ?? 0;
        int totalB = upB + downB;
        double ratioB = totalB == 0 ? 0 : (upB < downB ? upB : downB) / (upB > downB ? upB : downB);
        double scoreB = totalB * ratioB;

        return scoreB.compareTo(scoreA);
      });
    }

    _filteredPosts = temp;
  }

  void _handleVote(Map<String, dynamic> post, int val, AuthProvider auth) async {
    if (auth.status == AuthStatus.guest) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthScreen(fromInsideApp: true)));
      return;
    }

    final String postId = post["_id"];
    final String email = auth.email!;

    setState(() {
      final idx = _allPosts.indexWhere((p) => p["_id"] == postId);
      if (idx != -1) {
        final p = Map<String, dynamic>.from(_allPosts[idx]);
        List votes = List.from(p["votes"] ?? []);
        int up = p["upvotes"] ?? 0;
        int down = p["downvotes"] ?? 0;

        final existingVoteIdx = votes.indexWhere((v) => v["email"] == email);
        if (existingVoteIdx != -1) {
          int oldVal = int.tryParse(votes[existingVoteIdx]["vote"].toString()) ?? 0;
          if (oldVal == val) {
            votes.removeAt(existingVoteIdx);
            if (val == 1) up--; else down--;
          } else {
            votes[existingVoteIdx]["vote"] = val;
            if (val == 1) { up++; down--; } else { up--; down++; }
          }
        } else {
          votes.add({"email": email, "vote": val});
          if (val == 1) up++; else down++;
        }
        p["votes"] = votes;
        p["upvotes"] = up;
        p["downvotes"] = down;
        _allPosts[idx] = p;
        _applyFiltersAndSort();
      }
    });

    try {
      await DiscussionService.votePost(postId: postId, email: email, vote: val);

      _fetchPosts(silent: true);
    } catch (_) {

      _fetchPosts(silent: true);
    }
  }

  void _handleDelete(String postId, String authorEmail, String userEmail) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Post?"),
        content: const Text("This action cannot be undone. Are you sure?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Delete", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await DiscussionService.deletePost(postId, userEmail);
        _fetchPosts(silent: true);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final auth = context.watch<AuthProvider>();
    final unread = context.watch<UnreadProvider>();

    final Color scaffoldBg = isDark ? const Color(0xFF020617) : const Color(0xFFDAE0E6);
    final Color cardBg = isDark ? const Color(0xFF0F172A) : Colors.white;

    return Scaffold(
      backgroundColor: scaffoldBg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildSystemHeader(isDark, theme, auth, cardBg, unread),
          _buildSearchBar(isDark, theme, cardBg),
          _buildDualFilterTier(isDark, scaffoldBg),
          _isLoading || auth.status == AuthStatus.loading
              ? SliverToBoxAdapter(
                  child: Container(
                    height: 300,
                    alignment: Alignment.center,
                    child: const CircularProgressIndicator(color: Color(0xFF6366F1), strokeWidth: 2),
                  ),
                )
              : _filteredPosts.isEmpty 
                  ? const _EmptyState()
                  : SliverPadding(
                      padding: const EdgeInsets.only(top: 8),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, i) => _buildRedditStyleCard(_filteredPosts[i], auth, isDark, theme, cardBg),
                          childCount: _filteredPosts.length,
                        ),
                      ),
                    ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreatePostSheet(auth, isDark),
        backgroundColor: const Color(0xFF6366F1),
        child: const Icon(Icons.edit_note_rounded, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _buildSystemHeader(bool isDark, ThemeData theme, AuthProvider auth, Color cardBg, UnreadProvider unread) {
    return SliverToBoxAdapter(
      child: Container(
        color: cardBg,
        padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 10, 16, 10),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Discussion", style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -1.2)),
                if (auth.username != null)
                  Text("u/${auth.username}", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF6366F1).withOpacity(0.8))),
              ],
            ),
            const Spacer(),
            Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  icon: const Icon(Icons.mail_outline_rounded),
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const DmInboxScreen()));
                  },
                ),
                if (unread.chatCount > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.redAccent,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        unread.chatCount > 9 ? "9+" : unread.chatCount.toString(),
                        style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
            Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_none_rounded),
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationScreen()));
                  },
                ),
                if (unread.notificationCount > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.redAccent,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        unread.notificationCount > 9 ? "9+" : unread.notificationCount.toString(),
                        style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.account_circle_rounded), 
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
            ),
            IconButton(
              icon: const Icon(Icons.settings_rounded), 
              onPressed: () => showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) => const SettingsSheet()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(bool isDark, ThemeData theme, Color cardBg) {
    return SliverToBoxAdapter(
      child: Container(
        color: cardBg,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: TextField(
          controller: _searchController,
          onChanged: (v) {
            setState(() {
              _searchQuery = v;
              _applyFiltersAndSort();
            });
          },
          decoration: InputDecoration(
            hintText: "Search conversations...",
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            filled: true,
            fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[100],
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(vertical: 0),
          ),
        ),
      ),
    );
  }

  Widget _buildDualFilterTier(bool isDark, Color scaffoldBg) {
    final sortModes = ["New", "Old", "Top", "Controversial"];
    final categories = ["All", "Ask KGP", "Lost & Found", "General", "Funpost", "KGP News", "Academic", "Food", "Event", "Opportunity"];

    return SliverPersistentHeader(
      pinned: true,
      delegate: _SliverAppBarDelegate(
        minHeight: 110,
        maxHeight: 110,
        child: Container(
          width: double.infinity,
          color: scaffoldBg,
          child: Column(
            children: [

              SizedBox(
                height: 55,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  itemCount: sortModes.length,
                  itemBuilder: (ctx, i) {
                    final active = _sortBy == sortModes[i];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(sortModes[i], style: TextStyle(fontSize: 11, fontWeight: active ? FontWeight.bold : FontWeight.normal, color: active ? Colors.white : (isDark ? Colors.white60 : Colors.black54))),
                        selected: active,
                        onSelected: (s) { if (s) setState(() { _sortBy = sortModes[i]; _applyFiltersAndSort(); }); },
                        selectedColor: const Color(0xFF6366F1),
                        backgroundColor: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        showCheckmark: false,
                        side: BorderSide.none,
                      ),
                    );
                  },
                ),
              ),

              SizedBox(
                height: 55,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  itemCount: categories.length,
                  itemBuilder: (ctx, i) {
                    final active = _filterCategory == categories[i];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(categories[i], style: TextStyle(fontSize: 11, fontWeight: active ? FontWeight.bold : FontWeight.normal, color: active ? Colors.white : (isDark ? Colors.white38 : Colors.black38))),
                        selected: active,
                        onSelected: (s) { if (s) setState(() { _filterCategory = categories[i]; _applyFiltersAndSort(); }); },
                        selectedColor: categories[i] == "Lost & Found" ? Colors.redAccent : const Color(0xFF4F46E5),
                        backgroundColor: categories[i] == "Lost & Found" ? Colors.redAccent.withOpacity(0.05) : Colors.transparent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        showCheckmark: false,
                        side: active ? BorderSide.none : BorderSide(color: isDark ? Colors.white10 : Colors.black12),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRedditStyleCard(Map<String, dynamic> post, AuthProvider auth, bool isDark, ThemeData theme, Color cardBg) {
    final int uv = (post["votes"] as List? ?? []).any((v) => v["email"] == auth.email && v["vote"] == 1) ? 1 : ((post["votes"] as List? ?? []).any((v) => v["email"] == auth.email && v["vote"] == -1) ? -1 : 0);
    final int score = (post["upvotes"] ?? 0) - (post["downvotes"] ?? 0);
    final String cat = post["category"] ?? "General";

    final String authorDisplayName = post["author"] ?? "Anonymous";
    final bool isAuthor = post["authorEmail"] == auth.email;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      color: cardBg,
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DiscussionDetailScreen(post: post))).then((_) => _fetchPosts(silent: true)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(radius: 10, backgroundColor: theme.colorScheme.primary.withOpacity(0.1), child: Text(authorDisplayName.isNotEmpty ? authorDisplayName[0].toUpperCase() : "?", style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: theme.colorScheme.primary))),
                  const SizedBox(width: 8),
                  Text("u/$authorDisplayName", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  Text(" • ${TimeUtil.getTimeAgo(post['createdAt'])}", style: TextStyle(fontSize: 11, color: theme.hintColor)),
                  const Spacer(),
                  if (cat != "General") ...[
                    _buildFlairBadge(cat),
                    const SizedBox(width: 8),
                  ],
                  if (isAuthor) 
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.grey),
                      onPressed: () => _handleDelete(post["_id"], post["authorEmail"], auth.email),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(post["title"] ?? "No Title", style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, height: 1.25, letterSpacing: -0.4)),
              if (post["imageUrl"] != null && post["imageUrl"].toString().isNotEmpty) ...[
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ImagePreviewScreen(imageUrl: post["imageUrl"], heroTag: "post_${post["_id"]}"))),
                  child: Hero(
                    tag: "post_${post["_id"]}",
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        post["imageUrl"],
                        width: double.infinity,
                        height: 200,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(post["description"] ?? "", maxLines: 5, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: isDark ? Colors.white70 : Colors.black87, height: 1.5)),
              if (post["linkUrl"] != null && post["linkUrl"].toString().isNotEmpty) ...[
                const SizedBox(height: 10),
                InkWell(
                  onTap: () async {
                    final uri = Uri.parse(post["linkUrl"]);
                    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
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
              const SizedBox(height: 12),
              Row(
                children: [
                  _interactionPill(
                    child: Row(
                      children: [
                        _voteBtn(Icons.arrow_upward_rounded, uv == 1 ? Colors.orange : Colors.grey, () => _handleVote(post, 1, auth)),
                        const SizedBox(width: 2),
                        Text(score.toString(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: uv == 1 ? Colors.orange : (uv == -1 ? const Color(0xFF6366F1) : (isDark ? Colors.white : Colors.black)))),
                        const SizedBox(width: 2),
                        _voteBtn(Icons.arrow_downward_rounded, uv == -1 ? const Color(0xFF6366F1) : Colors.grey, () => _handleVote(post, -1, auth)),
                      ],
                    ),
                    isDark: isDark,
                  ),
                  const SizedBox(width: 12),
                  _interactionPill(
                    child: Row(
                      children: [
                        const Icon(Icons.mode_comment_outlined, size: 16, color: Colors.grey),
                        const SizedBox(width: 6),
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
                            return Text(total.toString(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold));
                          }
                        ),
                      ],
                    ),
                    isDark: isDark,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFlairBadge(String cat) {
    final color = _getFlairColor(cat);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(4), border: Border.all(color: color.withOpacity(0.2))),
      child: Text(cat.toLowerCase(), style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: color)),
    );
  }

  Color _getFlairColor(String cat) {
    switch (cat.toLowerCase()) {
      case 'funpost': return Colors.orange;
      case 'kgp news': return const Color(0xFF6366F1);
      case 'academic': return Colors.green;
      case 'food': return Colors.pinkAccent;
      case 'event': return Colors.amber;
      case 'opportunity': return Colors.cyan;
      case 'ask kgp': return Colors.indigoAccent;
      case 'lost & found': return Colors.redAccent;
      default: return Colors.grey;
    }
  }

  Widget _interactionPill({required Widget child, required bool isDark}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05), borderRadius: BorderRadius.circular(24)),
      child: child,
    );
  }

  Widget _voteBtn(IconData i, Color c, VoidCallback t) { return InkWell(onTap: t, borderRadius: BorderRadius.circular(4), child: Padding(padding: const EdgeInsets.all(4.0), child: Icon(i, size: 18, color: c))); }

  Future<void> _showCreatePostSheet(AuthProvider auth, bool isDark) async {
    if (auth.status == AuthStatus.guest) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthScreen(fromInsideApp: true)));
      return;
    }

    final hasUsername = await UsernameDialog.ensureUsername(context);
    if (!hasUsername) return; 

    final titleC = TextEditingController();
    final descC = TextEditingController();
    final linkC = TextEditingController();
    String cat = "General";
    File? selectedImage;
    bool isUploading = false;
    String? errorMessage;
    final cats = ["General", "Ask KGP", "Lost & Found", "Funpost", "KGP News", "Academic", "Food", "Event", "Opportunity"];

    showModalBottomSheet(
      context: context, 
      isScrollControlled: true, 
      backgroundColor: Colors.transparent, 
      builder: (ctx) => StatefulBuilder(
        builder: (context, setInternalState) {
          return Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom + 24, left: 24, right: 24, top: 24), 
            decoration: BoxDecoration(color: isDark ? const Color(0xFF0F172A) : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))), 
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min, 
                crossAxisAlignment: CrossAxisAlignment.start, 
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Create Hub Post", style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)), 
                      IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    value: cat, 
                    items: cats.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), 
                    onChanged: (v) => setInternalState(() => cat = v!), 
                    decoration: InputDecoration(labelText: "Select Category", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: titleC, decoration: InputDecoration(hintText: "Short catchy title", labelText: "Title", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))), 
                  const SizedBox(height: 12),
                  TextField(controller: descC, maxLines: 4, decoration: InputDecoration(hintText: "What's on your mind?", labelText: "Description", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))), 
                  const SizedBox(height: 12),
                  TextField(controller: linkC, decoration: InputDecoration(hintText: "https://example.com", labelText: "External Link (Optional)", prefixIcon: const Icon(Icons.link_rounded), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picker = ImagePicker();
                            final picked = await picker.pickImage(source: ImageSource.gallery);
                            if (picked != null) setInternalState(() => selectedImage = File(picked.path));
                          },
                          icon: const Icon(Icons.image_outlined),
                          label: Text(selectedImage == null ? "Attach Image" : "Change Image"),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      if (selectedImage != null) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: () => setInternalState(() => selectedImage = null),
                          icon: const Icon(Icons.close_rounded, color: Colors.redAccent),
                          style: IconButton.styleFrom(backgroundColor: Colors.redAccent.withOpacity(0.1)),
                        ),
                      ],
                    ],
                  ),
                  if (selectedImage != null) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(selectedImage!, height: 120, width: double.infinity, fit: BoxFit.cover),
                    ),
                  ],
                  if (errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                      child: Text(errorMessage!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 12),
                  ],
                  SizedBox(
                    width: double.infinity, 
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1), padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), 
                      onPressed: isUploading ? null : () async { 
                        if (titleC.text.isNotEmpty && descC.text.isNotEmpty) { 
                          setInternalState(() {
                            isUploading = true;
                            errorMessage = null;
                          });

                          try {
                            String? finalImageUrl;
                            if (selectedImage != null) {
                              final res = await ImgurService.uploadImage(selectedImage!);
                              if (res.error != null) {
                                throw Exception("Image Upload Failed: ${res.error}");
                              }
                              finalImageUrl = res.url;
                            }

                            await DiscussionService.createPost(
                              title: titleC.text, 
                              description: descC.text, 
                              email: auth.email!, 
                              category: cat,
                              imageUrl: finalImageUrl,
                              linkUrl: linkC.text.trim().isNotEmpty ? linkC.text.trim() : null,
                            ); 

                            if (context.mounted) {
                              Navigator.pop(ctx); 
                              _fetchPosts(silent: true); 
                            }
                          } catch (e) {
                            if (mounted) {
                              setInternalState(() => errorMessage = e.toString().replaceFirst('Exception: ', ''));
                            }
                          } finally {
                            if (mounted) setInternalState(() => isUploading = false);
                          }
                        } else {
                          setInternalState(() => errorMessage = "Please enter title and description");
                        }
                      }, 
                      child: isUploading 
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text("Post", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          );
        }
      )
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 48, color: Colors.grey.withOpacity(0.5)),
            const SizedBox(height: 16),
            const Text("No matches found", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final double minHeight;
  final double maxHeight;
  final Widget child;
  _SliverAppBarDelegate({required this.minHeight, required this.maxHeight, required this.child});
  @override double get minExtent => minHeight;
  @override double get maxExtent => maxHeight;
  @override Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => SizedBox.expand(child: child);
  @override bool shouldRebuild(_SliverAppBarDelegate old) => maxHeight != old.maxHeight || minHeight != old.minHeight || child != old.child;
}