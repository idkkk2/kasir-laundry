import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'login_page.dart';
import 'services.dart';
import 'transaction_form.dart';

class DashboardPage extends StatefulWidget {
  final String userRole; // 'master_admin' atau 'admin'

  const DashboardPage({super.key, required this.userRole});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _selectedIndex = 0;
  final TransactionService _trxService = TransactionService();

  // --- LOGIC HAK AKSES ---
  bool get isMasterAdmin => widget.userRole == 'master_admin';

  void _logout() async {
    await AuthService().logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
        (route) => false,
      );
    }
  }

  // --- TAB 1: RIWAYAT TRANSAKSI (Realtime dari Firebase) ---
  Widget _buildTransactionList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _trxService.getTransactions(),
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return const Center(child: Text("Terjadi Kesalahan"));
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = snapshot.data!.docs;

        if (data.isEmpty) {
          return const Center(child: Text("Belum ada transaksi"));
        }

        return ListView.builder(
          itemCount: data.length,
          padding: const EdgeInsets.all(12),
          itemBuilder: (context, index) {
            var doc = data[index];
            var trx = doc.data() as Map<String, dynamic>;
            String docId = doc.id;

            // Format Tanggal
            Timestamp? ts = trx['createdAt'];
            String dateStr = ts != null
                ? DateFormat('dd MMM yyyy, HH:mm').format(ts.toDate())
                : '-';

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 3,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: trx['status'] == 'Selesai'
                      ? Colors.green
                      : Colors.orange,
                  child: const Icon(
                    Icons.local_laundry_service,
                    color: Colors.white,
                  ),
                ),
                title: Text(
                  trx['customerName'] ?? 'No Name',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("${trx['serviceName']} • ${trx['weight']} Kg"),
                    Text(
                      dateStr,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    Text(
                      "Status: ${trx['status']}",
                      style: TextStyle(
                        color: trx['status'] == 'Selesai'
                            ? Colors.green
                            : Colors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // TOMBOL EDIT (Hanya Master Admin)
                    if (isMasterAdmin)
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TransactionFormPage(
                                docId: docId,
                                initialData: trx,
                              ),
                            ),
                          );
                        },
                      ),

                    // TOMBOL DELETE (Hanya Master Admin)
                    if (isMasterAdmin)
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _confirmDelete(docId),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmDelete(String docId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Hapus Data"),
        content: const Text("Yakin ingin menghapus transaksi ini?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () {
              _trxService.deleteTransaction(docId);
              Navigator.pop(ctx);
            },
            child: const Text("Hapus", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // --- TAB 2: LAPORAN (Hanya Master Admin) ---
  Widget _buildReportScreen() {
    if (!isMasterAdmin) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              "Akses Ditolak",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text("Hanya Master Admin yang bisa melihat laporan."),
          ],
        ),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _trxService.getTransactions(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());

        final docs = snapshot.data!.docs;
        double totalIncome = 0;
        int totalKg = 0;

        for (var doc in docs) {
          var data = doc.data() as Map<String, dynamic>;
          totalIncome += (data['totalPrice'] ?? 0);
          totalKg += (data['weight'] as num).toInt();
        }

        final currency = NumberFormat.currency(
          locale: 'id',
          symbol: 'Rp ',
          decimalDigits: 0,
        );

        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.analytics, size: 100, color: Colors.purple),
              const SizedBox(height: 20),
              const Text("Total Pendapatan", style: TextStyle(fontSize: 18)),
              Text(
                currency.format(totalIncome),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 20),
              const Text("Total Berat Cucian", style: TextStyle(fontSize: 18)),
              Text(
                "$totalKg Kg",
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(height: 40),
              Text("Total Transaksi: ${docs.length}"),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // List Halaman
    final List<Widget> pages = [_buildTransactionList(), _buildReportScreen()];

    return Scaffold(
      appBar: AppBar(
        title: Text("Dashboard (${isMasterAdmin ? 'Master' : 'Admin'})"),
        backgroundColor: isMasterAdmin
            ? Colors.purple.shade700
            : Colors.blue.shade700,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),

      body: pages[_selectedIndex],

      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TransactionFormPage(),
                  ),
                );
              },
              backgroundColor: isMasterAdmin ? Colors.purple : Colors.blue,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        selectedItemColor: isMasterAdmin ? Colors.purple : Colors.blue,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt),
            label: "Transaksi",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics),
            label: "Laporan",
          ),
        ],
      ),
    );
  }
}
