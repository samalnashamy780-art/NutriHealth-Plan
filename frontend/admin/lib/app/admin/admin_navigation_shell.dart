import 'package:flutter/material.dart';

class AdminNavigationShell extends StatelessWidget {
  const AdminNavigationShell({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nutrition Platform Administration'),
      ),
      body: const Center(
        child: Text(
          'Administration foundation',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
