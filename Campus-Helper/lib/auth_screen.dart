import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';
import 'otp_verify_screen.dart';
import 'forgot_password_screen.dart';

class AuthScreen extends StatefulWidget {
  final bool fromInsideApp;

  const AuthScreen({super.key, this.fromInsideApp = false});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final _nameController = TextEditingController();
  final _hallController = TextEditingController();
  final _regEmailController = TextEditingController();
  final _regPasswordController = TextEditingController();
  final _phoneController = TextEditingController();

  final _loginEmailController = TextEditingController();
  final _loginPasswordController = TextEditingController();

  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  void _showSnack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? Colors.red : Colors.green,
      ),
    );
  }

  Future<void> _register() async {
    final name = _nameController.text.trim();
    final hall = _hallController.text.trim();
    final email = _regEmailController.text.trim().toLowerCase();
    final password = _regPasswordController.text.trim();
    final phone = _phoneController.text.trim();

    if (name.isEmpty || hall.isEmpty || email.isEmpty || password.isEmpty || phone.isEmpty) {
      _showSnack("All fields required", error: true);
      return;
    }

    setState(() => _loading = true);

    final success = await context.read<AuthProvider>().register(
          name: name,
          hall: hall,
          email: email,
          password: password,
          phone: phone,
        );

    setState(() => _loading = false);

    if (!mounted) return;

    if (success) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpVerifyScreen(email: email),
        ),
      );
    } else {
      _showSnack("User already registered", error: true);
    }
  }

  Future<void> _login() async {
    final email = _loginEmailController.text.trim().toLowerCase();
    final password = _loginPasswordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showSnack("Enter email and password", error: true);
      return;
    }

    setState(() => _loading = true);

    final success = await context.read<AuthProvider>().login(
          email: email,
          password: password,
        );

    setState(() => _loading = false);

    if (!mounted) return;

    if (success) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      _showSnack("Invalid email or password", error: true);
    }
  }

  void _continueAsGuest() {
    context.read<AuthProvider>().continueAsGuest();

    if (widget.fromInsideApp) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const SizedBox(height: 40),

              Text(
                "Campus Helper",
                style: theme.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 30),

              TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(text: "Register"),
                  Tab(text: "Login"),
                ],
              ),

              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [

                    ListView(
                      children: [
                        const SizedBox(height: 30),

                        TextField(
                          controller: _nameController,
                          decoration:
                              const InputDecoration(labelText: "Full Name"),
                        ),

                        const SizedBox(height: 16),

                        TextField(
                          controller: _hallController,
                          decoration:
                              const InputDecoration(labelText: "Hall",hintText: "Write NA if not applicable",),
                        ),

                        const SizedBox(height: 16),

                        TextField(
                          controller: _regEmailController,
                          decoration:
                              const InputDecoration(labelText: "Email"),
                        ),

                        const SizedBox(height: 16),

                        TextField(
                          controller: _regPasswordController,
                          obscureText: true,
                          decoration:
                              const InputDecoration(labelText: "Password"),
                        ),

                        const SizedBox(height: 16),

                        TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration:
                              const InputDecoration(labelText: "Phone Number"),
                        ),

                        const SizedBox(height: 24),

                        ElevatedButton(
                          onPressed: _loading ? null : _register,
                          child: _loading
                              ? const CircularProgressIndicator(
                                  color: Colors.white)
                              : const Text("Register"),
                        ),

                        const SizedBox(height: 10),

                        TextButton(
                          onPressed: _continueAsGuest,
                          child: const Text("Continue as Guest"),
                        ),
                      ],
                    ),

                    ListView(
                      children: [
                        const SizedBox(height: 30),

                        TextField(
                          controller: _loginEmailController,
                          decoration:
                              const InputDecoration(labelText: "Email"),
                        ),

                        const SizedBox(height: 16),

                        TextField(
                          controller: _loginPasswordController,
                          obscureText: true,
                          decoration:
                              const InputDecoration(labelText: "Password"),
                        ),

                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ForgotPasswordScreen(),
                                ),
                              );
                            },
                            child: const Text("Forgot Password?"),
                          ),
                        ),
                        const SizedBox(height: 12),

                        ElevatedButton(
                          onPressed: _loading ? null : _login,
                          child: _loading
                              ? const CircularProgressIndicator(
                                  color: Colors.white)
                              : const Text("Login"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
