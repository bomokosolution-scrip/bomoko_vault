import 'package:flutter/material.dart';

import 'firebase_admin.dart';
import 'github_tab.dart';

void openAdmin(BuildContext c) =>
    Navigator.of(c).push(MaterialPageRoute(builder: (_) => const AdminPage()));

/// Panneau admin : "Firebase" pilote tout en direct (config, licences, toast),
/// "GitHub" sert uniquement à construire et héberger l'APK (CI/CD).
class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Admin • Bomoko', style: TextStyle(fontWeight: FontWeight.w800)),
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.bolt_rounded), text: 'Firebase'),
            Tab(icon: Icon(Icons.rocket_launch_rounded), text: 'GitHub'),
          ]),
        ),
        body: const TabBarView(children: [FirebaseAdminTab(), GitHubTab()]),
      ),
    );
  }
}
