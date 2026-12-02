import 'package:flutter/material.dart';

import '../main.dart';

class AuthShell extends StatelessWidget {
  final String title;
  final Widget child;
  const AuthShell({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: kTeal,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420), child: child),
        ),
      ),
    );
  }
}

final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

void showMsg(BuildContext context, String text, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(text),
    backgroundColor: error ? Colors.red[700] : kTeal,
  ));
}
