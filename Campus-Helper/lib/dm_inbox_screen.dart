import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';
import 'services/chat_service.dart';
import 'chat_screen.dart';
import 'utils/time_util.dart';
import 'username_dialog.dart';
import 'unread_provider.dart';

class DmInboxScreen extends StatefulWidget {
  const DmInboxScreen({super.key});

  @override
  State<DmInboxScreen> createState() => _DmInboxScreenState();
}

class _DmInboxScreenState extends State<DmInboxScreen> {
  List<dynamic> _threads = [];
  bool _isLoading = true;
  String? _error;
  int _lastCount = 0;

  @override
  void initState() {
    super.initState();
    _fetchThreads();
  }

  Future<void> _fetchThreads({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    if (auth.username == null) {
      final hasUsername = await UsernameDialog.ensureUsername(context);
      if (!hasUsername) {
        if (mounted) Navigator.pop(context);
        return;
      }
    }

    try {
      final threads = await ChatService.getThreads(auth.username!);
      if (mounted) {
        setState(() {
          _threads = threads;
          _isLoading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _showNewChatDialog() {
    final controller = TextEditingController();
    bool checking = false;
    String? errorMsg;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: const Text("New Message", style: TextStyle(fontWeight: FontWeight.bold)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: controller,
                  decoration: InputDecoration(
                    labelText: "Enter username",
                    prefixText: "u/",
                    errorText: errorMsg,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  autofocus: true,
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1), foregroundColor: Colors.white),
                onPressed: checking ? null : () async {
                  final target = controller.text.trim();
                  if (target.isNotEmpty) {
                    setStateDialog(() { checking = true; errorMsg = null; });
                    final exists = await ChatService.checkUserExists(target);
                    if (exists) {
                      if (context.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        Navigator.push(
                          this.context,
                          MaterialPageRoute(builder: (_) => ChatScreen(otherUsername: target)),
                        ).then((_) => _fetchThreads());
                      }
                    } else {
                      setStateDialog(() { checking = false; errorMsg = "User does not exist"; });
                    }
                  }
                },
                child: checking 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text("Message"),
              )
            ],
          );
        }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final unread = context.watch<UnreadProvider>();

    if (unread.chatCount != _lastCount) {
      _lastCount = unread.chatCount;
      Future.microtask(() => _fetchThreads(silent: true));
    }

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF030617) : Colors.white,
      appBar: AppBar(
        title: const Text("Messages", style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.5)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black),
        titleTextStyle: TextStyle(color: isDark ? Colors.white : Colors.black, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)))
        : _error != null
          ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
          : _threads.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.forum_outlined, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    const Text("No messages yet", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text("Tap the + button to start a conversation", style: TextStyle(color: Colors.grey)),
                  ],
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: _threads.length,
                separatorBuilder: (context, index) => Divider(height: 1, color: isDark ? Colors.white10 : Colors.black12, indent: 70),
                itemBuilder: (context, index) {
                  final thread = _threads[index];
                  final latest = thread["latestMessage"];
                  final bool isUnread = thread["unreadCount"] > 0;

                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    leading: CircleAvatar(
                      radius: 24,
                      backgroundColor: Colors.grey.withOpacity(0.2),
                      child: Text(thread["otherUsername"][0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    title: Text("u/${thread["otherUsername"]}", style: TextStyle(fontWeight: isUnread ? FontWeight.w900 : FontWeight.bold, fontSize: 15)),
                    subtitle: Text(
                      latest["text"] ?? "",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isUnread ? (isDark ? Colors.white : Colors.black87) : Colors.grey,
                        fontWeight: isUnread ? FontWeight.w600 : FontWeight.normal
                      ),
                    ),
                    trailing: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(TimeUtil.getTimeAgo(latest["createdAt"]), style: TextStyle(fontSize: 12, color: isUnread ? const Color(0xFF6366F1) : Colors.grey)),
                        if (isUnread) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(color: Color(0xFF6366F1), shape: BoxShape.circle),
                            child: Text(thread["unreadCount"].toString(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          )
                        ]
                      ],
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ChatScreen(otherUsername: thread["otherUsername"])),
                      ).then((_) => _fetchThreads());
                    },
                  );
                },
              ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showNewChatDialog,
        backgroundColor: const Color(0xFF6366F1),
        child: const Icon(Icons.add_comment_rounded, color: Colors.white),
      ),
    );
  }
}
