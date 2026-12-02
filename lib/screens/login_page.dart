import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'auth_form.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _email.text.trim(), password: _pass.text);
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/services');
    } on FirebaseAuthException catch (e) {
      final msg = (e.code == 'invalid-credential' ||
              e.code == 'wrong-password' ||
              e.code == 'user-not-found')
          ? 'Incorrect email or password'
          : (e.message ?? e.code);
      if (mounted) showMsg(context, msg, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Login',
      child: Form(
        key: _form,
        child: Column(children: [
          const Icon(Icons.lock_open, size: 56),
          const SizedBox(height: 20),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
                labelText: 'Email', prefixIcon: Icon(Icons.email)),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Email is required';
              if (!emailRegex.hasMatch(v.trim())) return 'Enter a valid email';
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _pass,
            obscureText: true,
            decoration: const InputDecoration(
                labelText: 'Password', prefixIcon: Icon(Icons.lock)),
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Password is required' : null,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _login,
            child: _busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Login'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pushReplacementNamed(context, '/register'),
            child: const Text('New here? Create an account'),
          ),
        ]),
      ),
    );
  }
}
