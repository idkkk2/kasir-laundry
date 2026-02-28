import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/auth_services.dart';
import '../auth/login_page.dart';

import 'admin_dashboard.dart';
import '../../ui/master_admin/dashboard/master_dashboard.dart';

class DashboardRouter extends StatelessWidget {
  final UserModel user;

  const DashboardRouter({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    switch (user.role) {
      case UserRole.masterAdmin:
        return MasterAdminDashboard(user: user);

      case UserRole.admin:
        return AdminDashboard(user: user);

      default:
        return Scaffold(
          appBar: AppBar(title: const Text("Akses Ditolak")),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  "Akses Ditolak! Role pengguna tidak ditemukan.",
                  style: TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () async {
                    await AuthService().signOut();
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginPage()),
                      (route) => false,
                    );
                  },
                  child: const Text("Kembali ke Login"),
                ),
              ],
            ),
          ),
        );
    }
  }
}
