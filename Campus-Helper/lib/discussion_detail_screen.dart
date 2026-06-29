import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/discussion_service.dart';
import 'auth_provider.dart';
import 'auth_screen.dart';
import 'utils/time_util.dart';
import 'utils/image_preview_screen.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'services/imgur_service.dart';
import 'username_dialog.dart';
import 'chat_screen.dart';

class DiscussionDetailScreen extends StatefulWidget {
  final Map<String, dynamic> post;

  const DiscussionDetailScreen({super.key, required this.post});

  @override
  State<DiscussionDetailScreen> createState() => _DiscussionDetailScreenState();
}

class _DiscussionDetailScreenState extends State<DiscussionDetailScreen> {
  final TextEditingController _commentController = TextEditingController();
  late List<dynamic> _localComments;

  int _upvotes = 0;
  int _downvotes = 0;
  List _votes = [];
  bool _isSending = false;
  File? _selectedImage;
  String? _commentLinkUrl;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _localComments = List.from(widget.post["comments"] ?? []);
    _sortComments();
    _upvotes = int.tryParse(widget.post["upvotes"]?.toString() ?? '0') ?? 0;
    _downvotes = int.tryParse(widget.post["downvotes"]?.toString() ?? '0') ?? 0;
    _votes = widget.post["votes"] ?? [];
  }

  void _sortComments() {
    _localComments.sort((a, b) {
      int scoreA = (int.tryParse(a["upvotes"]?.toString() ?? '0') ?? 0) - (int.tryParse(a["downvotes"]?.toString() ?? '0') ?? 0);
      int scoreB = (int.tryParse(b["upvotes"]?.toString() ?? '0') ?? 0) - (int.tryParse(b["downvotes"]?.toString() ?? '0') ?? 0);
      return scoreB.compareTo(scoreA); 
    });
  }

  int get _voteDiff => _upvotes - _downvotes;

  int _getUserVote(List votes, String email) {
    if (votes.isEmpty || email.isEmpty) return 0;
    try {
      final userVote = votes.firstWhere((v) => v["email"] == email, orElse: () => null);
      if (userVote == null) return 0;
      return int.tryParse(userVote["vote"]?.toString() ?? '0') ?? 0;
    } catch (_) { return 0; }
  }

  void _handlePostVoteOptimistic(int voteValue, AuthProvider auth) async {
    if (auth.status == AuthStatus.guest) return;
    setState(() {
      int oldVote = _getUserVote(_votes, auth.email);
      if (oldVote == voteValue) {
        _votes.removeWhere((v) => v["email"] == auth.email);
        if (voteValue == 1) _upvotes--; else _downvotes--;
      } else {
        if (oldVote != 0) {
          if (oldVote == 1) _upvotes--; else _downvotes--;
          final idx = _votes.indexWhere((v) => v["email"] == auth.email);
          _votes[idx]["vote"] = voteValue;
        } else { _votes.add({"email": auth.email, "vote": voteValue}); }
        if (voteValue == 1) _upvotes++; else _downvotes++;
      }
    });
    try {
      final result = await DiscussionService.votePost(postId: widget.post["_id"], email: auth.email, vote: voteValue);
      if (mounted) setState(() { _upvotes = result["upvotes"]; _downvotes = result["downvotes"]; _refreshFullData(); });
    } catch (_) {}
  }

  Future<void> _refreshFullData([Map<String, dynamic>? updatedPost]) async {
    try {
      if (updatedPost == null) {
        final posts = await DiscussionService.getPosts();
        updatedPost = posts.firstWhere((p) => p["_id"] == widget.post["_id"], orElse: () => {});
      }

      if (updatedPost != null && updatedPost.isNotEmpty && mounted) {
        setState(() {
          _localComments = List.from(updatedPost!["comments"] ?? []);
          _sortComments();
          _upvotes = int.tryParse(updatedPost["upvotes"]?.toString() ?? '0') ?? 0;
          _downvotes = int.tryParse(updatedPost["downvotes"]?.toString() ?? '0') ?? 0;
          _votes = updatedPost["votes"] ?? [];
        });
      }
    } catch (_) {}
  }

  Future<void> _submitComment(AuthProvider auth) async {
    if (_commentController.text.trim().isEmpty && _selectedImage == null) return;

    final hasUsername = await UsernameDialog.ensureUsername(context);
    if (!hasUsername) return;

    setState(() => _isSending = true);

    String? finalImageUrl;
    if (_selectedImage != null) {
      final res = await ImgurService.uploadImage(_selectedImage!);
      finalImageUrl = res.url;
    }

    final updatedPost = await DiscussionService.addComment(
      postId: widget.post["_id"], 
      email: auth.email, 
      comment: _commentController.text.trim(),
      imageUrl: finalImageUrl,
      linkUrl: _commentLinkUrl,
    );

    _commentController.clear();
    setState(() {
      _selectedImage = null;
      _commentLinkUrl = null;
      _localComments = List.from(updatedPost["comments"] ?? []);
      _sortComments();
      _isSending = false;
    });
  }

  void _handleDeletePost(String postId, String userEmail) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Post?"),
        content: const Text("This action cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Delete", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await DiscussionService.deletePost(postId, userEmail);
        if (mounted) Navigator.pop(context, true);
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isGuest = auth.status == AuthStatus.guest;
    final userVote = _getUserVote(_votes, auth.email);
    final String authorName = widget.post["author"] ?? "Anonymous";
    final String cat = widget.post["category"] ?? "General";
    final bool isAuthor = widget.post["authorEmail"] == auth.email;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF030617) : Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0, 
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context, true)),
        title: Text("$cat", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
        actions: [
          if (isAuthor) 
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.grey),
              onPressed: () => _handleDeletePost(widget.post["_id"], auth.email),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          CircleAvatar(radius: 12, backgroundColor: _getFlairColor(cat).withOpacity(0.1), child: Text(authorName.isNotEmpty ? authorName[0].toUpperCase() : "?", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _getFlairColor(cat)))),
                          const SizedBox(width: 8),
                          Text("u/$authorName", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          Text(" • ${TimeUtil.getTimeAgo(widget.post["createdAt"])}", style: TextStyle(fontSize: 11, color: theme.hintColor)),
                          if (authorName != "Anonymous" && authorName.isNotEmpty && authorName != auth.username)
                            IconButton(
                              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: Color(0xFF6366F1)),
                              onPressed: () async {
                                final hasUsername = await UsernameDialog.ensureUsername(context);
                                if (hasUsername) {
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(otherUsername: authorName)));
                                }
                              },
                              padding: const EdgeInsets.only(left: 8),
                              constraints: const BoxConstraints(),
                            ),
                        ]),
                        const SizedBox(height: 16),
                        _buildFlair(cat),
                        const SizedBox(height: 8),
                        Text(widget.post["title"] ?? "No Title", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, height: 1.15, letterSpacing: -0.8)),
                        if (widget.post["imageUrl"] != null && widget.post["imageUrl"].toString().isNotEmpty) ...[
                          const SizedBox(height: 16),
                          GestureDetector(
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ImagePreviewScreen(imageUrl: widget.post["imageUrl"], heroTag: "post_${widget.post["_id"]}"))),
                            child: Hero(
                              tag: "post_${widget.post["_id"]}",
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.network(widget.post["imageUrl"], width: double.infinity, fit: BoxFit.cover, errorBuilder: (_,__,___) => const SizedBox.shrink()),
                              ),
                            ),
                          ),
                        ],
                        if (widget.post["linkUrl"] != null && widget.post["linkUrl"].toString().isNotEmpty) ...[
                          const SizedBox(height: 16),
                          InkWell(
                            onTap: () async {
                              final uri = Uri.parse(widget.post["linkUrl"]);
                              if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: const Color(0xFF6366F1).withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.15))),
                              child: Row(
                                children: [
                                  const Icon(Icons.link_rounded, size: 18, color: Color(0xFF6366F1)),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(widget.post["linkUrl"], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF6366F1)))),
                                  const Icon(Icons.open_in_new_rounded, size: 14, color: Color(0xFF6366F1)),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Text(widget.post["description"] ?? "", style: TextStyle(height: 1.5, fontSize: 16, color: isDark ? Colors.white.withOpacity(0.9) : Colors.black87)),
                        const SizedBox(height: 24),
                        Row(children: [
                           _buildVotePill(userVote, _voteDiff, isGuest, () => _handlePostVoteOptimistic(1, auth), () => _handlePostVoteOptimistic(-1, auth), isDark),
                           const SizedBox(width: 12),
                           _buildCommentCountPill(
                             _localComments.fold(0, (acc, c) => acc + 1 + (c["replies"] as List? ?? []).length), 
                             isDark
                           ),
                        ]),
                      ],
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: Divider(height: 1, thickness: 0.5)),
                if (_localComments.isEmpty)
                  SliverFillRemaining(hasScrollBody: false, child: _buildEmptyState(theme))
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) => _PremiumCommentWidget(comment: Map<String, dynamic>.from(_localComments[i]), allReplies: _localComments[i]["replies"] ?? [], category: cat, postId: widget.post["_id"], auth: auth, isGuest: isGuest, onUpdate: _refreshFullData, depth: 0),
                      childCount: _localComments.length,
                    ),
                  ),
                const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
              ],
            ),
          ),
          _buildReplyBar(isGuest, auth, theme, isDark),
        ],
      ),
    );
  }

  Widget _buildFlair(String cat) {
    if (cat == "General") return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: _getFlairColor(cat).withOpacity(0.1), borderRadius: BorderRadius.circular(6), border: Border.all(color: _getFlairColor(cat).withOpacity(0.2))),
      child: Text(cat.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: _getFlairColor(cat), letterSpacing: 0.8)),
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

  Widget _buildEmptyState(ThemeData theme) {
    return Center(child: Padding(padding: const EdgeInsets.all(40.0), child: Column(children: [Icon(Icons.chat_bubble_outline, size: 40, color: theme.hintColor.withOpacity(0.2)), const SizedBox(height: 12), Text("Be the first to comment", style: TextStyle(color: theme.hintColor, fontSize: 13))])));
  }

  Widget _buildVotePill(int uv, int diff, bool g, VoidCallback onUp, VoidCallback onDown, bool isDark) {
    return Container(
      decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withAlpha(20), borderRadius: BorderRadius.circular(24)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(icon: Icon(Icons.arrow_upward_rounded, size: 20, color: uv == 1 ? Colors.orange : Colors.grey), onPressed: g ? null : onUp),
        Text(diff.toString(), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: uv == 1 ? Colors.orange : (uv == -1 ? const Color(0xFF6366F1) : (isDark ? Colors.white : Colors.black)))),
        IconButton(icon: Icon(Icons.arrow_downward_rounded, size: 20, color: uv == -1 ? const Color(0xFF6366F1) : Colors.grey), onPressed: g ? null : onDown),
      ]),
    );
  }

  Widget _buildCommentCountPill(int count, bool isDark) {
    return Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withAlpha(20), borderRadius: BorderRadius.circular(24)), child: Row(children: [const Icon(Icons.mode_comment_outlined, size: 18, color: Colors.grey), const SizedBox(width: 8), Text(count.toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13))]));
  }

  Widget _buildReplyBar(bool g, AuthProvider auth, ThemeData theme, bool isDark) {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 8, 16, MediaQuery.of(context).padding.bottom + 8),
      decoration: BoxDecoration(color: isDark ? const Color(0xFF0F172A) : Colors.white, border: Border(top: BorderSide(color: Colors.grey.withOpacity(0.1)))),
      child: g ? Center(child: TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthScreen(fromInsideApp: true))), child: const Text("Log in to comment", style: TextStyle(fontWeight: FontWeight.bold))))
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_selectedImage != null || _commentLinkUrl != null) 
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        if (_selectedImage != null)
                          Stack(
                            children: [
                              ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(_selectedImage!, width: 60, height: 60, fit: BoxFit.cover)),
                              Positioned(right: 0, top: 0, child: GestureDetector(onTap: () => setState(() => _selectedImage = null), child: Container(decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle), child: const Icon(Icons.close, size: 14, color: Colors.white)))),
                            ],
                          ),
                        if (_selectedImage != null && _commentLinkUrl != null) const SizedBox(width: 8),
                        if (_commentLinkUrl != null)
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(color: const Color(0xFF6366F1).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                              child: Row(
                                children: [
                                  const Icon(Icons.link_rounded, size: 14, color: Color(0xFF6366F1)),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(_commentLinkUrl!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF6366F1)))),
                                  GestureDetector(onTap: () => setState(() => _commentLinkUrl = null), child: const Icon(Icons.close, size: 16, color: Color(0xFF6366F1))),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                Row(children: [
                  IconButton(
                    icon: Icon(Icons.image_outlined, color: _selectedImage != null ? const Color(0xFF6366F1) : Colors.grey),
                    onPressed: () async {
                      final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
                      if (picked != null) setState(() => _selectedImage = File(picked.path));
                    },
                  ),
                  IconButton(
                    icon: Icon(Icons.link_rounded, color: _commentLinkUrl != null ? const Color(0xFF6366F1) : Colors.grey),
                    onPressed: () async {
                      final controller = TextEditingController(text: _commentLinkUrl);
                      final url = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(title: const Text("Add Link"), content: TextField(controller: controller, decoration: const InputDecoration(hintText: "https://...")), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")), TextButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text("Add"))]));
                      if (url != null && url.isNotEmpty) setState(() => _commentLinkUrl = url);
                    },
                  ),
                  Expanded(child: TextField(controller: _commentController, decoration: InputDecoration(hintText: "Add a comment", hintStyle: const TextStyle(fontSize: 13), filled: true, fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withAlpha(15), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none)))),
                  const SizedBox(width: 8),
                  _isSending ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : TextButton(onPressed: () => _submitComment(auth), child: const Text("Post", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF6366F1)))),
                ]),
              ],
            ),
    );
  }
}

class _PremiumCommentWidget extends StatefulWidget {
  final Map<String, dynamic> comment;
  final List<dynamic> allReplies;
  final String category;
  final String postId;
  final AuthProvider auth;
  final bool isGuest;
  final VoidCallback onUpdate;
  final int depth;
  final String? parentId;

  const _PremiumCommentWidget({
    required this.comment,
    required this.allReplies,
    required this.category,
    required this.postId,
    required this.auth,
    required this.isGuest,
    required this.onUpdate,
    required this.depth,
    this.parentId,
  });

  @override
  State<_PremiumCommentWidget> createState() => _PremiumCommentWidgetState();
}

class _PremiumCommentWidgetState extends State<_PremiumCommentWidget> {
  bool _isCollapsed = false;

  int _getUserVote(List votes, String email) {
    if (votes.isEmpty || email.isEmpty) return 0;
    try {
      final uv = votes.firstWhere((v) => v["email"] == email, orElse: () => null);
      if (uv == null) return 0;
      return int.tryParse(uv["vote"]?.toString() ?? '0') ?? 0;
    } catch (_) { return 0; }
  }

  void _handleDeleteAction(BuildContext context) async {
    final bool isReply = widget.depth > 0;
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isReply ? "Delete Reply?" : "Delete Comment?"),
        content: const Text("This action cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Delete", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      try {
        if (isReply) {
          await DiscussionService.deleteReply(widget.postId, widget.parentId!, widget.comment["_id"], widget.auth.email);
        } else {
          await DiscussionService.deleteComment(widget.postId, widget.comment["_id"], widget.auth.email);
        }
        widget.onUpdate();
      } catch (e) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  void _showReplySheet(BuildContext context, bool isDark) async {
    if (widget.isGuest) { Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthScreen(fromInsideApp: true))); return; }

    final hasUsername = await UsernameDialog.ensureUsername(context);
    if (!hasUsername) return;

    final controller = TextEditingController();
    File? replyImage;
    String? replyLink;
    bool isReplyUploading = false;

    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (ctx) => StatefulBuilder(
      builder: (context, setReplyState) {
        return Container(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom + 24, left: 24, right: 24, top: 24), 
          decoration: BoxDecoration(color: isDark ? const Color(0xFF0F172A) : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))), 
          child: Column(
            mainAxisSize: MainAxisSize.min, 
            crossAxisAlignment: CrossAxisAlignment.start, 
            children: [
              Text("Replying to u/${widget.comment['user']}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)), 
              const SizedBox(height: 16), 
              TextField(controller: controller, autofocus: true, maxLines: 3, decoration: InputDecoration(hintText: "Your thoughts...", border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)), filled: true, fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withAlpha(10))), 
              const SizedBox(height: 12),
              Row(
                children: [
                  IconButton(icon: Icon(Icons.image_outlined, color: replyImage != null ? const Color(0xFF6366F1) : Colors.grey), onPressed: () async { final p = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70); if (p != null) setReplyState(() => replyImage = File(p.path)); }),
                  IconButton(
                    icon: Icon(Icons.link_rounded, color: replyLink != null ? const Color(0xFF6366F1) : Colors.grey),
                    onPressed: () async {
                      final c = TextEditingController(text: replyLink);
                      final url = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(title: const Text("Add Link"), content: TextField(controller: c, decoration: const InputDecoration(hintText: "https://...")), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")), TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text("Add"))]));
                      if (url != null && url.isNotEmpty) setReplyState(() => replyLink = url);
                    },
                  ),
                  if (replyImage != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Stack(
                        children: [
                          ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(replyImage!, width: 40, height: 40, fit: BoxFit.cover)),
                          Positioned(right: 0, top: 0, child: GestureDetector(onTap: () => setReplyState(() => replyImage = null), child: Container(decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle), child: const Icon(Icons.close, size: 10, color: Colors.white)))),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16), 
              SizedBox(width: double.infinity, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1), padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), onPressed: isReplyUploading ? null : () async { 
                if (controller.text.trim().isEmpty && replyImage == null) return; 
                setReplyState(() => isReplyUploading = true);

                String? fImg;
                if (replyImage != null) {
                  final r = await ImgurService.uploadImage(replyImage!);
                  fImg = r.url;
                }

                final targetCommentId = widget.depth == 0 ? widget.comment["_id"] : widget.parentId!;
                final updatedPost = await DiscussionService.addReply(postId: widget.postId, commentId: targetCommentId, email: widget.auth.email, comment: controller.text, imageUrl: fImg, linkUrl: replyLink, replyToId: widget.depth > 0 ? widget.comment["_id"] : null); 
                if (ctx.mounted) Navigator.pop(ctx); 

                widget.onUpdate(); 
              }, child: isReplyUploading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text("Post Reply", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)))),
            ]
          )
        );
      }
    ));
  }

  Widget _voteIcon(IconData i, Color c, VoidCallback t) { return InkWell(onTap: t, borderRadius: BorderRadius.circular(4), child: Icon(i, size: 22, color: c)); }

  Widget _labelIcon(IconData? i, String l, Color c, VoidCallback t) { 
    return InkWell(
      onTap: t, 
      child: Row(children: [
        if (i != null) ...[Icon(i, size: 18, color: c), const SizedBox(width: 6)],
        Text(l, style: TextStyle(color: c, fontSize: 13, fontWeight: FontWeight.bold))
      ])
    ); 
  }

  @override
  Widget build(BuildContext context) {
    if (widget.depth > 6) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final votes = widget.comment["votes"] as List? ?? [];
    final userVote = _getUserVote(votes, widget.auth.email);
    final int score = (int.tryParse(widget.comment["upvotes"]?.toString() ?? '0') ?? 0) - (int.tryParse(widget.comment["downvotes"]?.toString() ?? '0') ?? 0);
    final bool isAuthor = widget.comment["authorEmail"] == widget.auth.email;
    final bool isDeleted = widget.comment["isDeleted"] == true;

    final String? currentId = widget.depth == 0 ? null : widget.comment["_id"];
    final List<dynamic> childReplies = widget.allReplies.where((r) => r["replyToId"] == currentId).toList();

    childReplies.sort((a, b) {
      final tA = DateTime.parse(a["createdAt"]);
      final tB = DateTime.parse(b["createdAt"]);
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
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                     CircleAvatar(radius: 10, backgroundColor: Colors.grey.withOpacity(0.1), child: isDeleted ? const Icon(Icons.close, size: 10, color: Colors.grey) : Text(widget.comment["user"] != null && widget.comment["user"].isNotEmpty && !isDeleted ? widget.comment["user"][0].toUpperCase() : "?", style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold))),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(child: Text(isDeleted ? "u/[deleted]" : "u/${widget.comment["user"]}", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDeleted ? Colors.grey : null), overflow: TextOverflow.ellipsis)),
                          if (!isDeleted) Text(" • ${TimeUtil.getTimeAgo(widget.comment["createdAt"])}", style: const TextStyle(fontSize: 11, color: Colors.grey)),
                          if (_isCollapsed && childReplies.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(left: 8.0),
                              child: Text("+${childReplies.length}", style: const TextStyle(fontSize: 11, color: Color(0xFF6366F1), fontWeight: FontWeight.bold)),
                            ),
                        ],
                      ),
                    ),
                    if (!isDeleted && !_isCollapsed && widget.comment["user"] != null && widget.comment["user"].toString().isNotEmpty && widget.comment["user"] != widget.auth.username)
                      IconButton(
                        icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15, color: Color(0xFF6366F1)),
                        onPressed: () async {
                          final hasUsername = await UsernameDialog.ensureUsername(context);
                          if (hasUsername) {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(otherUsername: widget.comment["user"])));
                          }
                        },
                        padding: const EdgeInsets.only(left: 8),
                        constraints: const BoxConstraints(),
                      ),
                    const Spacer(),
                    if (!isDeleted && !_isCollapsed && isAuthor) 
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.grey),
                        onPressed: () => _handleDeleteAction(context),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                  ]),
                  if (!_isCollapsed) ...[
                    const SizedBox(height: 6),
                    Text(isDeleted ? "[deleted]" : (widget.comment["comment"] ?? ""), style: TextStyle(fontSize: 15, height: 1.5, fontStyle: isDeleted ? FontStyle.italic : FontStyle.normal, color: isDeleted ? Colors.grey : (isDark ? Colors.white.withOpacity(0.9) : Colors.black87))),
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
                        onTap: () async {
                          final uri = Uri.parse(widget.comment["linkUrl"]);
                          if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
                        },
                        child: Text(widget.comment["linkUrl"], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF6366F1), decoration: TextDecoration.underline)),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
          if (!_isCollapsed && !isDeleted) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 12, bottom: 8),
              child: Row(children: [
                 _voteIcon(Icons.arrow_upward_rounded, userVote == 1 ? Colors.orange : Colors.grey, () async {
                  if (widget.isGuest) return;

                  setState(() {
                    List v = List.from(widget.comment["votes"] ?? []);
                    int up = int.tryParse(widget.comment["upvotes"]?.toString() ?? '0') ?? 0;
                    int down = int.tryParse(widget.comment["downvotes"]?.toString() ?? '0') ?? 0;

                    final idx = v.indexWhere((vote) => vote["email"] == widget.auth.email);
                    if (idx != -1) {
                      int old = int.tryParse(v[idx]["vote"].toString()) ?? 0;
                      if (old == 1) { v.removeAt(idx); up--; }
                      else { v[idx]["vote"] = 1; up++; down--; }
                    } else {
                      v.add({"email": widget.auth.email, "vote": 1});
                      up++;
                    }
                    widget.comment["votes"] = v;
                    widget.comment["upvotes"] = up;
                    widget.comment["downvotes"] = down;
                  });

                  if (widget.depth > 0) {
                    await DiscussionService.voteReply(postId: widget.postId, commentId: widget.parentId!, replyId: widget.comment["_id"], email: widget.auth.email, vote: 1);
                  } else {
                    await DiscussionService.voteComment(postId: widget.postId, commentId: widget.comment["_id"], email: widget.auth.email, vote: 1);
                  }
                  widget.onUpdate();
                }),
                const SizedBox(width: 8),
                Text(score.toString(), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: userVote != 0 ? (userVote == 1 ? Colors.orange : const Color(0xFF6366F1)) : Colors.grey)),
                const SizedBox(width: 8),
                _voteIcon(Icons.arrow_downward_rounded, userVote == -1 ? const Color(0xFF6366F1) : Colors.grey, () async {
                  if (widget.isGuest) return;

                  setState(() {
                    List v = List.from(widget.comment["votes"] ?? []);
                    int up = int.tryParse(widget.comment["upvotes"]?.toString() ?? '0') ?? 0;
                    int down = int.tryParse(widget.comment["downvotes"]?.toString() ?? '0') ?? 0;

                    final idx = v.indexWhere((vote) => vote["email"] == widget.auth.email);
                    if (idx != -1) {
                      int old = int.tryParse(v[idx]["vote"].toString()) ?? 0;
                      if (old == -1) { v.removeAt(idx); down--; }
                      else { v[idx]["vote"] = -1; up--; down++; }
                    } else {
                      v.add({"email": widget.auth.email, "vote": -1});
                      down++;
                    }
                    widget.comment["votes"] = v;
                    widget.comment["upvotes"] = up;
                    widget.comment["downvotes"] = down;
                  });

                  if (widget.depth > 0) {
                    await DiscussionService.voteReply(postId: widget.postId, commentId: widget.parentId!, replyId: widget.comment["_id"], email: widget.auth.email, vote: -1);
                  } else {
                    await DiscussionService.voteComment(postId: widget.postId, commentId: widget.comment["_id"], email: widget.auth.email, vote: -1);
                  }
                  widget.onUpdate();
                }),
                const SizedBox(width: 20),
                _labelIcon(Icons.reply_outlined, "Reply", Colors.grey, () => _showReplySheet(context, isDark)),
              ]),
            ),
          ],
          if (!_isCollapsed && childReplies.isNotEmpty) 
            Column(
              children: childReplies.map((r) => _PremiumCommentWidget(
                comment: Map<String, dynamic>.from(r), 
                allReplies: widget.allReplies, 
                category: widget.category, 
                postId: widget.postId, 
                auth: widget.auth, 
                isGuest: widget.isGuest, 
                onUpdate: widget.onUpdate, 
                depth: widget.depth + 1, 
                parentId: widget.depth == 0 ? widget.comment["_id"] : widget.parentId
              )).toList().cast<Widget>()
            ),
        ],
      ),
    );
  }
}