import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';
import 'auth_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isGuest = auth.status == AuthStatus.guest;

    return Scaffold(

      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Profile', style: TextStyle(fontWeight: FontWeight.w900)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (!isGuest)
            IconButton(
              icon: const Icon(Icons.edit_note_rounded, size: 28, color: Color(0xFF6366F1)),
              onPressed: () => _showEditProfileModal(context, auth),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),

            Center(
              child: Column(
                children: [
                  _buildAvatar(theme, isGuest),
                  const SizedBox(height: 16),
                  Text(
                    isGuest ? 'Guest Access' : auth.name,
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isGuest ? 'Sign in to sync your data' : auth.email,
                    style: TextStyle(
                      color: isDark ? Colors.white38 : Colors.black38,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05)),
                ),
                child: Column(
                  children: [
                    _buildInfoRow(
                      context, 
                      label: "Account Type", 
                      value: isGuest ? "Guest" : "Student / IITKGP",
                      icon: Icons.verified_user_rounded,
                      iconColor: isGuest ? Colors.amber : Colors.blue,
                    ),
                    const Divider(height: 32, thickness: 0.5),
                    _buildInfoRow(
                      context, 
                      label: "Status", 
                      value: isGuest ? "Limited" : "Full Access",
                      icon: Icons.shield_rounded,
                      iconColor: isGuest ? Colors.grey : Colors.green,
                    ),
                    if (!isGuest) ...[
                      const Divider(height: 32, thickness: 0.5),
                      _buildInfoRow(
                        context, 
                        label: "Hall", 
                        value: auth.hall,
                        icon: Icons.home_work_rounded,
                        iconColor: Colors.deepPurple,
                      ),
                      const Divider(height: 32, thickness: 0.5),
                      _buildInfoRow(
                        context, 
                        label: "Phone", 
                        value: auth.userPhone.isEmpty ? "Not set" : auth.userPhone,
                        icon: Icons.phone_android_rounded,
                        iconColor: Colors.orange,
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const Spacer(),

            Padding(
              padding: const EdgeInsets.all(24),
              child: _buildActionButton(context, auth, isGuest, theme),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(ThemeData theme, bool isGuest) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isGuest ? Colors.amber.withOpacity(0.5) : theme.colorScheme.primary.withOpacity(0.5),
          width: 2,
        ),
      ),
      child: CircleAvatar(
        radius: 54,
        backgroundColor: isGuest ? Colors.amber.withOpacity(0.1) : theme.colorScheme.primary.withOpacity(0.1),
        child: Icon(
          isGuest ? Icons.face_unlock_rounded : Icons.person_rounded,
          size: 56,
          color: isGuest ? Colors.amber : theme.colorScheme.primary,
        ),
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, {required String label, required String value, required IconData icon, required Color iconColor}) {
    return Row(
      children: [
        Icon(icon, size: 20, color: iconColor),
        const SizedBox(width: 16),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.grey)),
        const Spacer(),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
      ],
    );
  }

  Widget _buildActionButton(BuildContext context, AuthProvider auth, bool isGuest, ThemeData theme) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: isGuest ? theme.colorScheme.primary : const Color(0xFFEF4444).withOpacity(0.1),
          foregroundColor: isGuest ? Colors.white : const Color(0xFFEF4444),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          side: isGuest ? BorderSide.none : const BorderSide(color: Color(0xFFEF4444), width: 1.5),
        ),
        onPressed: () {
          if (isGuest) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AuthScreen(fromInsideApp: true)),
            );
          } else {
            auth.logout();
            Navigator.pop(context);
          }
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(isGuest ? Icons.login_rounded : Icons.logout_rounded),
            const SizedBox(width: 12),
            Text(
              isGuest ? 'Login to Sync Data' : 'Sign Out',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditProfileModal(BuildContext context, AuthProvider auth) {
    final nameController = TextEditingController(text: auth.name);
    final hallController = TextEditingController(text: auth.hall);
    final phoneController = TextEditingController(text: auth.userPhone);
    bool isLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;

            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                top: 32, left: 24, right: 24
              ),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Edit Profile",
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.5),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Keep your info up to date for better service",
                      style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 13),
                    ),
                    const SizedBox(height: 24),
                    _buildEditField(isDark, "Full Name", Icons.person_outline_rounded, nameController),
                    const SizedBox(height: 16),
                    _buildEditField(isDark, "Hall of Residence", Icons.home_work_outlined, hallController),
                    const SizedBox(height: 16),
                    _buildEditField(isDark, "Phone Number", Icons.phone_enabled_outlined, phoneController, keyboard: TextInputType.phone),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6366F1),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        onPressed: isLoading ? null : () async {
                          if (nameController.text.isEmpty || hallController.text.isEmpty || phoneController.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("All fields are required"))
                            );
                            return;
                          }
                          setModalState(() => isLoading = true);
                          final success = await auth.updateProfile(
                            name: nameController.text.trim(),
                            hall: hallController.text.trim(),
                            phone: phoneController.text.trim(),
                          );
                          if (success) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Profile updated successfully"))
                            );
                          } else {
                            setModalState(() => isLoading = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Failed to update profile"), backgroundColor: Colors.red)
                            );
                          }
                        },
                        child: isLoading 
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text("Save Changes", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }

  Widget _buildEditField(bool isDark, String label, IconData icon, TextEditingController controller, {TextInputType keyboard = TextInputType.text}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboard,
          style: const TextStyle(fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 20),
            filled: true,
            fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ],
    );
  }
}