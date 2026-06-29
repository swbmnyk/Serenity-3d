import 'package:flutter/material.dart';
import 'services/notification_service.dart';
import 'discussion_detail_screen.dart';
import 'services/discussion_service.dart';
import 'auth_provider.dart';
import 'package:provider/provider.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.email == null) return;
    setState(() => _isLoading = true);
    final items = await NotificationService.getNotifications(auth.email!);
    if (mounted) {
      setState(() {
        _notifications = items;
        _isLoading = false;
      });
    }

    await NotificationService.markAllAsRead(auth.email!);
  }

  String _timeAgo(String? dateStr) {
    if (dateStr == null) return "";
    try {
      final date = DateTime.parse(dateStr);
      final diff = DateTime.now().difference(date);
      if (diff.inMinutes < 1) return "now";
      if (diff.inMinutes < 60) return "${diff.inMinutes}m";
      if (diff.inHours < 24) return "${diff.inHours}h";
      if (diff.inDays < 7) return "${diff.inDays}d";
      return "${(diff.inDays / 7).floor()}w";
    } catch (_) {
      return "";
    }
  }

  Future<void> _openPost(String postId) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    try {
      final posts = await DiscussionService.getPosts();
      final post = posts.firstWhere((p) => p["_id"] == postId, orElse: () => {});
      if (post.isNotEmpty && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DiscussionDetailScreen(post: post),
          ),
        );
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF020617) : const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Notifications", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)))
          : _notifications.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_off_outlined, size: 48, color: Colors.grey.withOpacity(0.4)),
                      const SizedBox(height: 12),
                      Text("No notifications yet", style: TextStyle(color: Colors.grey.withOpacity(0.6), fontWeight: FontWeight.w600)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetch,
                  color: const Color(0xFF6366F1),
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: _notifications.length,
                    itemBuilder: (ctx, i) => _buildNotifTile(_notifications[i], isDark),
                  ),
                ),
    );
  }

  Widget _buildNotifTile(Map<String, dynamic> notif, bool isDark) {
    final isComment = notif["type"] == "comment";
    final isRead = notif["read"] == true;
    final sender = notif["senderUsername"] ?? "Someone";
    final postTitle = notif["postTitle"] ?? "a post";
    final snippet = notif["snippet"] ?? "";
    final time = _timeAgo(notif["createdAt"]);

    return GestureDetector(
      onTap: () {
        final postId = notif["postId"];
        if (postId != null) _openPost(postId);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isRead
              ? (isDark ? const Color(0xFF1E293B) : Colors.white)
              : (isDark ? const Color(0xFF1E293B).withOpacity(0.9) : const Color(0xFFEEF2FF)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isRead
                ? (isDark ? Colors.white10 : Colors.grey.shade200)
                : const Color(0xFF6366F1).withOpacity(0.2),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isComment
                    ? const Color(0xFF6366F1).withOpacity(0.1)
                    : Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isComment ? Icons.chat_bubble_rounded : Icons.reply_rounded,
                size: 16,
                color: isComment ? const Color(0xFF6366F1) : Colors.orange,
              ),
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    text: TextSpan(
                      style: TextStyle(fontSize: 13, color: isDark ? Colors.white : Colors.black87),
                      children: [
                        TextSpan(text: "u/$sender ", style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF6366F1))),
                        TextSpan(text: isComment ? "commented on " : "replied to your comment on "),
                        TextSpan(text: postTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (snippet.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      "\"$snippet\"",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: isDark ? Colors.white38 : Colors.black38),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),

            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(time, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.white30 : Colors.black26)),
                if (!isRead) ...[
                  const SizedBox(height: 6),
                  Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF6366F1), shape: BoxShape.circle)),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
