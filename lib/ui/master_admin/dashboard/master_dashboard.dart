import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// --- IMPORTS ---
import '../../../models/user_model.dart';
import '../../../services/auth_services.dart';
import '../../../pages/auth/login_page.dart';
import '../../../pages/transaction/transaction_list_screen.dart';
import '../../../pages/customer/customer_list_screen.dart';
import '../services/service_list_screen.dart';
import '../staff/staff_list_screen.dart';
import '../report/master_report_screen.dart';
import '../report/activity_log_screen.dart';

class MasterAdminDashboard extends StatefulWidget {
  final UserModel user;

  const MasterAdminDashboard({super.key, required this.user});

  @override
  State<MasterAdminDashboard> createState() => _MasterAdminDashboardState();
}

class _MasterAdminDashboardState extends State<MasterAdminDashboard> {
  int _selectedIndex = 0;

  // --- WARNA TEMA ---
  final Color _primaryDark = const Color(0xFF1E3A8A);
  final Color _primaryLight = const Color(0xFF3B82F6);

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // List Halaman (Tab) - Pastikan urutannya SAMA dengan BottomNavigationBar
    final List<Widget> pages = [
      _buildDashboardHome(context), // Index 0: Beranda
      TransactionListScreen(
        user: widget.user,
        isReadOnly: true,
      ), // Index 1: Transaksi
      // const ActivityLogScreen(), // Index 2: Aktivitas (Log)
      const CustomerListScreen(isReadOnly: true), // Index 3: Pelanggan
      const MasterReportScreen(), // Index 4: Laporan
    ];

    return Scaffold(
      backgroundColor: Colors.grey[100],
      // Body berubah sesuai tab yang dipilih
      body: pages[_selectedIndex],

      // Bottom Bar Selalu Muncul
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: _primaryDark,
          unselectedItemColor: Colors.grey[400],
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
          showUnselectedLabels: true,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_rounded),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_rounded),
              label: 'Transaksi',
            ),
            //BottomNavigationBarItem(
            //icon: Icon(Icons.security),
            //label: 'Aktivitas',
            //),
            BottomNavigationBarItem(
              icon: Icon(Icons.people_rounded),
              label: 'Pelanggan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.analytics_rounded),
              label: 'Laporan',
            ),
          ],
        ),
      ),
    );
  }

  // --- HALAMAN BERANDA ---
  Widget _buildDashboardHome(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    DateTime now = DateTime.now();
    DateTime startOfDay = DateTime(now.year, now.month, now.day);
    DateTime endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

    return SingleChildScrollView(
      child: Column(
        children: [
          // 1. HEADER & HERO CARD
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                height: 220,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_primaryDark, _primaryLight],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(40),
                    bottomRight: Radius.circular(40),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 60, 24, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Dashboard Owner",
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _tryGetName(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.logout,
                                color: Colors.white,
                              ),
                              onPressed: () => _handleLogout(context),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Floating Stat Card
              Positioned(
                top: 150,
                left: 20,
                right: 20,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: _primaryDark.withOpacity(0.15),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('transaksi')
                        .where(
                          'created_at',
                          isGreaterThanOrEqualTo: Timestamp.fromDate(
                            startOfDay,
                          ),
                        )
                        .where(
                          'created_at',
                          isLessThanOrEqualTo: Timestamp.fromDate(endOfDay),
                        )
                        .snapshots(),
                    builder: (context, snapshot) {
                      double totalOmset = 0;
                      int totalItem = 0;
                      int totalNota = 0;

                      if (snapshot.hasData) {
                        for (var doc in snapshot.data!.docs) {
                          final data = doc.data() as Map<String, dynamic>;

                          // Filter Data Sampah
                          if (data['is_deleted'] == true) continue;

                          totalNota++;
                          totalOmset +=
                              (data['total_price'] as num?)?.toDouble() ?? 0;

                          List items = data['items'] ?? [];
                          for (var item in items) {
                            totalItem += (item['qty'] as num).toInt();
                          }
                        }
                      }

                      return Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.monetization_on,
                                        color: Colors.green,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        "Omzet Hari Ini",
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    currencyFormatter.format(totalOmset),
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      color: _primaryDark,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          const Divider(height: 1),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: _buildMiniStat(
                                  "Total Item",
                                  "$totalItem Pcs",
                                  Icons.local_laundry_service,
                                  Colors.orange,
                                ),
                              ),
                              const SizedBox(width: 15),
                              Expanded(
                                child: _buildMiniStat(
                                  "Transaksi",
                                  "$totalNota Nota",
                                  Icons.receipt_long,
                                  Colors.blue,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 160),

          // 2. MENU GRID
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Menu Utama",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
                const SizedBox(height: 16),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.85,
                  children: [
                    // TOMBOL KASIR (Pindah Tab -> Index 1)
                    _buildMenuButton(
                      icon: Icons.point_of_sale,
                      label: "Transaksi",
                      color: Colors.blueAccent,
                      onTap: () {
                        setState(() {
                          _selectedIndex = 1;
                        });
                      },
                    ),

                    // TOMBOL PELANGGAN (Pindah Tab -> Index 3)
                    _buildMenuButton(
                      icon: Icons.people_alt,
                      label: "Pelanggan",
                      color: Colors.teal,
                      onTap: () {
                        setState(() {
                          _selectedIndex = 3;
                        });
                      },
                    ),

                    // TOMBOL LAYANAN (Halaman Baru -> Tetap Push)
                    _buildMenuButton(
                      icon: Icons.inventory_2,
                      label: "Layanan",
                      color: Colors.purple,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ServiceListScreen(),
                        ),
                      ),
                    ),

                    // TOMBOL STAF (Halaman Baru -> Tetap Push)
                    _buildMenuButton(
                      icon: Icons.manage_accounts,
                      label: "Staf Admin",
                      color: Colors.orange,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const StaffListScreen(),
                        ),
                      ),
                    ),

                    // TOMBOL LAPORAN (Pindah Tab -> Index 4)
                    _buildMenuButton(
                      icon: Icons.bar_chart,
                      label: "Laporan",
                      color: Colors.indigo,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MasterReportScreen(),
                        ),
                      ),
                    ),

                    // TOMBOL LOG AKTIVITAS (Pindah Tab -> Index 2)
                    _buildMenuButton(
                      icon: Icons.manage_accounts,
                      label: "Log Aktivitas",
                      color: Colors.redAccent,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ActivityLogScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // --- HELPER FUNCTIONS ---
  String _tryGetName() {
    try {
      return widget.user.name;
    } catch (e) {
      return widget.user.email.split('@')[0];
    }
  }

  Future<void> _handleLogout(BuildContext context) async {
    await AuthService().signOut();
    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );
    }
  }

  Widget _buildMiniStat(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.grey[800],
                ),
              ),
              Text(
                label,
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMenuButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.08),
                spreadRadius: 2,
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 30),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
