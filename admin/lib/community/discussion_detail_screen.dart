import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/discussion_service.dart';
import '../utils/time_util.dart'; 
import '../utils/url_util.dart';
import '../utils/image_preview_screen.dart';

class DiscussionDetailScreen extends StatefulWidget {
  final Map<String, dynamic> post;
  final String adminEmail;
  final String adminUsername;
  final VoidCallback onUpdate;

  const DiscussionDetailScreen({super.key, required this.post, required this.adminEmail, required this.adminUsername, required this.onUpdate});

  @override
  State<DiscussionDetailScreen> createState() => _DiscussionDetailScreenState();
}

class _DiscussionDetailScreenState extends State<DiscussionDetailScreen> {
  late Map<String, dynamic> _post;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _post = widget.post;
  }

  Future<void> _refreshData() async {
    final posts = await DiscussionService.getPosts();
    final updated = posts.firstWhere((p) => p["_id"] == _post["_id"], orElse: () => _post);
    setState(() => _post = updated);
    widget.onUpdate();
  }

  int _calculateTotalComments() {
    int total = 0;
    final comments = _post["comments"] as List? ?? [];

    final activeComments = comments.where((c) => c["isDeleted"] != true).toList();
    total += activeComments.length;
    for (var c in activeComments) {
      final replies = c["replies"] as List? ?? [];

      total += replies.where((r) => r["isDeleted"] != true).length;
    }
    return total;
  }

  Future<void> _deleteComment(String commentId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Comment?"),
        content: const Text("This will permanently remove the comment and all its replies."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Delete", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await DiscussionService.adminDeleteComment(_post["_id"], commentId);
        _refreshData();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Delete failed: $e")));
      }
    }
  }

  Future<void> _deleteReply(String commentId, String replyId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Reply?"),
        content: const Text("This will permanently remove this reply."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Delete", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await DiscussionService.adminDeleteReply(_post["_id"], commentId, replyId);
        _refreshData();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Delete failed: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final List<dynamic> rawComments = _post["comments"] as List? ?? [];
    final List<dynamic> comments = List.from(rawComments);

    comments.sort((a, b) {
      int scoreA = (a["upvotes"] ?? 0) - (a["downvotes"] ?? 0);
      int scoreB = (b["upvotes"] ?? 0) - (b["downvotes"] ?? 0);
      return scoreB.compareTo(scoreA);
    });

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.transparent, 
        elevation: 0, 
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _refreshData,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPostHeader(isDark),
                  const SizedBox(height: 12),
                  Text(_post["title"] ?? "No Title", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: -0.5)),
                  if (_post["imageUrl"] != null && _post["imageUrl"].toString().isNotEmpty) ...[
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ImagePreviewScreen(imageUrl: _post["imageUrl"], heroTag: "post_detail_${_post["_id"]}"))),
                      child: Hero(
                        tag: "post_detail_${_post["_id"]}",
                        child: ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.network(_post["imageUrl"], width: double.infinity, fit: BoxFit.cover)),
                      ),
                    ),
                  ],
                  if (_post["linkUrl"] != null && _post["linkUrl"].toString().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () => UrlUtil.launchURL(_post["linkUrl"]),
                      child: Text(_post["linkUrl"], style: const TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.bold, decoration: TextDecoration.underline)),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(_post["description"] ?? "", style: TextStyle(height: 1.5, fontSize: 16, color: isDark ? Colors.white70 : Colors.black54)),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 12),
                  Text("Comments (${_calculateTotalComments()})", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  const SizedBox(height: 16),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: comments.length,
                    itemBuilder: (ctx, i) => _AdminCommentWidget(
                      comment: Map<String, dynamic>.from(comments[i]),
                      allReplies: comments[i]["replies"] ?? [],
                      postId: _post["_id"],
                      onUpdate: _refreshData,
                      depth: 0,
                      deleteComment: _deleteComment,
                      deleteReply: _deleteReply,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPostHeader(bool isDark) {
    return Row(
      children: [
        CircleAvatar(radius: 12, backgroundColor: const Color(0xFF6366F1).withOpacity(0.1), child: Text(_post["author"][0].toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF6366F1)))),
        const SizedBox(width: 8),
        Text("u/${_post["author"]}", style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
        const Spacer(),
        _buildFlair(_post["category"] ?? "General"),
      ],
    );
  }

  Widget _buildFlair(String label) {
    return Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: const Color(0xFF6366F1).withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF6366F1))));
  }
}

class _AdminCommentWidget extends StatefulWidget {
  final Map<String, dynamic> comment;
  final List<dynamic> allReplies;
  final String postId;
  final VoidCallback onUpdate;
  final int depth;
  final String? parentId;
  final Function(String) deleteComment;
  final Function(String, String) deleteReply;

  const _AdminCommentWidget({
    required this.comment,
    required this.allReplies,
    required this.postId,
    required this.onUpdate,
    required this.depth,
    this.parentId,
    required this.deleteComment,
    required this.deleteReply,
  });

  @override
  State<_AdminCommentWidget> createState() => _AdminCommentWidgetState();
}

class _AdminCommentWidgetState extends State<_AdminCommentWidget> {
  bool _isCollapsed = false;

  @override
  Widget build(BuildContext context) {
    if (widget.depth > 6) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isDeleted = widget.comment["isDeleted"] == true;

    final String? currentId = widget.depth == 0 ? null : widget.comment["_id"];
    final List<dynamic> childReplies = widget.allReplies.where((r) => r["replyToId"] == currentId).toList();

    childReplies.sort((a, b) {
      final tA = DateTime.parse(a["createdAt"] ?? DateTime.now().toIso8601String());
      final tB = DateTime.parse(b["createdAt"] ?? DateTime.now().toIso8601String());
      return tA.compareTo(tB);
    });

    return Container(
      padding: EdgeInsets.only(left: widget.depth == 0 ? 0 : (widget.depth > 4 ? 8 : 16)),
      margin: EdgeInsets.only(left: widget.depth == 0 ? 0 : (widget.depth > 4 ? 4 : 8)),
      decoration: BoxDecoration(
        color: widget.depth > 0 ? (isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.02)) : Colors.transparent,
        border: Border(
          left: BorderSide(
            color: widget.depth == 0 ? Colors.transparent : (isDark ? Colors.white.withOpacity(0.12) : Colors.black.withOpacity(0.15)), 
            width: 2.0 
          )
        )
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _isCollapsed = !_isCollapsed),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 10, 
                        backgroundColor: Colors.grey.withOpacity(0.1), 
                        child: isDeleted 
                          ? const Icon(Icons.close, size: 10, color: Colors.grey) 
                          : Text(
                              widget.comment["user"] != null && widget.comment["user"].isNotEmpty 
                                ? widget.comment["user"][0].toUpperCase() 
                                : "?", 
                              style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Color(0xFF6366F1))
                            )
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                isDeleted ? "u/[deleted]" : "u/${widget.comment["user"]}", 
                                style: TextStyle(
                                  fontWeight: FontWeight.bold, 
                                  fontSize: 13, 
                                  color: isDeleted ? Colors.grey : const Color(0xFF6366F1)
                                ), 
                                overflow: TextOverflow.ellipsis
                              )
                            ),
                            if (!isDeleted) ...[
                              Text(" • ${TimeUtil.formatTimeAgo(widget.comment["createdAt"])}", style: const TextStyle(fontSize: 11, color: Colors.grey)),
                            ],
                            if (_isCollapsed && childReplies.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(left: 8.0),
                                child: Text("+${childReplies.length}", style: const TextStyle(fontSize: 11, color: Color(0xFF6366F1), fontWeight: FontWeight.bold)),
                              ),
                          ],
                        ),
                      ),
                      if (!isDeleted)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                          onPressed: () {
                            if (widget.depth == 0) {
                              widget.deleteComment(widget.comment["_id"]);
                            } else {
                              widget.deleteReply(widget.parentId!, widget.comment["_id"]);
                            }
                          },
                        ),
                    ],
                  ),
                  if (!_isCollapsed) ...[
                    const SizedBox(height: 6),
                    Text(
                      isDeleted ? "[deleted]" : (widget.comment["comment"] ?? ""), 
                      style: TextStyle(
                        fontSize: 14, 
                        height: 1.4, 
                        fontStyle: isDeleted ? FontStyle.italic : FontStyle.normal,
                        color: isDeleted ? Colors.grey : (isDark ? Colors.white70 : Colors.black87)
                      )
                    ),
                    if (widget.comment["imageUrl"] != null && widget.comment["imageUrl"].toString().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ImagePreviewScreen(imageUrl: widget.comment["imageUrl"], heroTag: "comment_${widget.comment["_id"] ?? widget.comment["createdAt"]}"))),
                        child: Hero(
                          tag: "comment_${widget.comment["_id"] ?? widget.comment["createdAt"]}",
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(widget.comment["imageUrl"], height: 150, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_,__,___) => const SizedBox.shrink()),
                          ),
                        ),
                      ),
                    ],
                    if (widget.comment["linkUrl"] != null && widget.comment["linkUrl"].toString().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () => UrlUtil.launchURL(widget.comment["linkUrl"]),
                        child: Text(widget.comment["linkUrl"], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF6366F1), decoration: TextDecoration.underline)),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
          if (!_isCollapsed && childReplies.isNotEmpty)
            Column(
              children: childReplies.map((r) => _AdminCommentWidget(
                comment: Map<String, dynamic>.from(r),
                allReplies: widget.allReplies,
                postId: widget.postId,
                onUpdate: widget.onUpdate,
                depth: widget.depth + 1,
                parentId: widget.depth == 0 ? widget.comment["_id"] : widget.parentId,
                deleteComment: widget.deleteComment,
                deleteReply: widget.deleteReply,
              )).toList().cast<Widget>(),
            ),
        ],
      ),
    );
  }
}
