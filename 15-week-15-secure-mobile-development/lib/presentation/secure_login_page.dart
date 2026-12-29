import 'package:flutter/material.dart';

import '../security/log_redactor.dart';
import '../security/token_store.dart';

typedef AuthExecutor = Future<({String access, String refresh})> Function(
  String email,
  String password,
);

/// Halaman login terhardening: validasi input ketat, dispose controller,
/// dan pesan error ramah pengguna tanpa mengekspos detail internal.
class SecureLoginPage extends StatefulWidget {
  final TokenStore tokenStore;
  final AuthExecutor onAuthenticate;

  const SecureLoginPage({
    super.key,
    required this.tokenStore,
    required this.onAuthenticate,
  });

  @override
  State<SecureLoginPage> createState() => _SecureLoginPageState();
}

class _SecureLoginPageState extends State<SecureLoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _isAuthenticated = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final token = await widget.tokenStore.readAccess();
    if (!mounted) return;
    if (token != null && token.trim().isNotEmpty) {
      setState(() => _isAuthenticated = true);
    }
  }

  @override
  void dispose() {
    _emailController.clear();
    _passwordController.clear();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateInputs(String email, String password) {
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(email)) {
      return 'Format email tidak valid.';
    }
    if (password.length < 8) {
      return 'Kata sandi minimal 8 karakter.';
    }
    return null;
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final validationError = _validateInputs(email, password);

    if (validationError != null) {
      setState(() => _errorMessage = validationError);
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final session = await widget.onAuthenticate(email, password);
      await widget.tokenStore.save(session.access, session.refresh);
      _passwordController.clear();
      if (!mounted) return;
      setState(() {
        _isAuthenticated = true;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = LogRedactor.toSafeUserMessage(e);
        _loading = false;
      });
    }
  }

  Future<void> _logout() async {
    await widget.tokenStore.clear();
    if (!mounted) return;
    setState(() {
      _isAuthenticated = false;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Secure Login')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _isAuthenticated
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Sesi Aktif Terautentikasi',
                      key: Key('authenticated_status'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      key: const Key('logout_button'),
                      onPressed: _logout,
                      child: const Text('Logout'),
                    ),
                  ],
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextField(
                    key: const Key('email_input'),
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('password_input'),
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Kata Sandi'),
                  ),
                  const SizedBox(height: 16),
                  if (_errorMessage != null)
                    Text(
                      _errorMessage!,
                      key: const Key('login_error_text'),
                      style: const TextStyle(color: Colors.red),
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    key: const Key('login_submit_button'),
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const CircularProgressIndicator()
                        : const Text('Login'),
                  ),
                ],
              ),
      ),
    );
  }
}
