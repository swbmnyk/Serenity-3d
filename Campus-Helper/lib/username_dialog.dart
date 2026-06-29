import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';

class UsernameDialog {

  static Future<bool> ensureUsername(BuildContext context) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);

    if (auth.username != null && auth.username!.isNotEmpty) {
      return true;
    }

    final bool? result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const _UsernamePrompt(),
    );

    return result ?? false;
  }
}

class _UsernamePrompt extends StatefulWidget {
  const _UsernamePrompt({super.key});

  @override
  State<_UsernamePrompt> createState() => _UsernamePromptState();
}

class _UsernamePromptState extends State<_UsernamePrompt> {
  final TextEditingController _usernameController = TextEditingController();
  bool _isLoading = false;
  String? _errorText;

  Future<void> _submit() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final userText = _usernameController.text.trim();

    if (userText.length < 3) {
      setState(() => _errorText = "Must be at least 3 characters");
      return;
    }

    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    final success = await auth.createUsername(userText);

    if (mounted) {
      setState(() => _isLoading = false);
      if (success) {
        Navigator.pop(context, true);
      } else {
        setState(() => _errorText = "Username taken or error occurred");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text("Anonymous Identity", style: TextStyle(fontWeight: FontWeight.w900)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Before posting or commenting, you need to create a secret username. This keeps you anonymous from other users.", 
            style: TextStyle(fontSize: 14, color: isDark ? Colors.white70 : Colors.black87)
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _usernameController,
            decoration: InputDecoration(
              labelText: "Secret Username",
              prefixIcon: const Icon(Icons.person_outline_rounded),
              errorText: _errorText,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false), 
          child: const Text("Cancel"),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6366F1),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _isLoading 
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Text("Create"),
        )
      ],
    );
  }
}
