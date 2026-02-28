import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:kasir_app/pages/customer/customer_list_screen.dart';
import 'package:kasir_app/pages/report/daily_report_screen.dart';

// Import halaman daftar transaksi & Input Transaksi
import '../transaction/transaction_list_screen.dart';
import '../transaction/transaction_input_screen.dart'; // <--- IMPORT PENTING

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    // Buat rentang waktu hari ini (00:00 - 23:59)
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);

    // Stream transaksi hari ini
    final transactionsStream = FirebaseFirestore.instance
        .collection('transaksi')
        .where(
          'created_at',
          isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart),
        )
        .where('created_at', isLessThanOrEqualTo: Timestamp.fromDate(todayEnd))
        .snapshots();

    final formatter = NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ------- HEADER -------
          const Text(
            'Selamat Datang, Kasir!',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 5),
          Text(
            DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(now),
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),

          const SizedBox(height: 20),

          // ------- STREAM BUILDER (DATA REALTIME) -------
          StreamBuilder<QuerySnapshot>(
            stream: transactionsStream,
            builder: (context, snapshot) {
              // 1. Loading
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              // 2. Error (Biasanya karena Index belum dibuat di Firebase Console)
              if (snapshot.hasError) {
                // Tampilkan pesan friendly agar user tidak panik
                return Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.red.shade50,
                  child: const Text(
                    "Menunggu inisialisasi data... (Cek konsol jika developer)",
                  ),
                );
              }

              // 3. Hitung Data (Jika kosong tetap tampil 0)
              double totalOmset = 0;
              int totalPesanan = 0;
              int pesananSiapAmbil = 0;

              if (snapshot.hasData) {
                totalPesanan = snapshot.data!.docs.length;
                for (var doc in snapshot.data!.docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  // Pastikan field 'total_price' di firebase berupa number
                  totalOmset +=
                      (data['total_price'] as num?)?.toDouble() ?? 0.0;

                  // Hitung status
                  if (data['status'] == 'Siap Ambil') {
                    pesananSiapAmbil++;
                  }
                }
              }

              // ------ TAMPILAN KARTU RINGKASAN ------
              return Column(
                children: [
                  _buildSummaryCard(
                    context,
                    title: 'Total Omset Hari Ini',
                    value: formatter.format(totalOmset),
                    icon: Icons.monetization_on,
                    color: Colors.green.shade700,
                    bgColor: Colors.green.shade50,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryCard(
                          context,
                          title: 'Pesanan Baru',
                          value: '$totalPesanan',
                          icon: Icons.shopping_bag,
                          color: Colors.blue.shade700,
                          bgColor: Colors.blue.shade50,
                          isSmall: true,
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: _buildSummaryCard(
                          context,
                          title: 'Siap Diambil',
                          value: '$pesananSiapAmbil',
                          icon: Icons.check_circle,
                          color: Colors.orange.shade700,
                          bgColor: Colors.orange.shade50,
                          isSmall: true,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 30),

          // ------- AKSI CEPAT (QUICK ACTIONS) -------
          const Text(
            'Aksi Cepat',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 15),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildQuickActionButton(
                context,
                icon: Icons.add_circle,
                label: 'Transaksi\nBaru',
                color: Colors.blue,
                onTap: () {
                  // Langsung ke Form Input
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const TransactionInputScreen(),
                    ),
                  );
                },
              ),
              _buildQuickActionButton(
                context,
                icon: Icons.history,
                label: 'Riwayat\nTransaksi',
                color: Colors.orange,
                onTap: () {
                  // Ke List Transaksi
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const TransactionListScreen(),
                    ),
                  );
                },
              ),
              _buildQuickActionButton(
                context,
                icon: Icons.people_alt,
                label: 'Data\nPelanggan',
                color: Colors.teal,
                onTap: () {
                  // Ke List Transaksi
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CustomerListScreen(),
                    ),
                  );
                },
              ),
              _buildQuickActionButton(
                context,
                icon: Icons.bar_chart,
                label: 'Laporan',
                color: Colors.indigo,
                onTap: () {
                  // Ke List Transaksi
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const DailyReportScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ------- WIDGET: CARD RINGKASAN -------
  Widget _buildSummaryCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color bgColor,
    bool isSmall = false, // Opsi untuk kartu kecil (Grid)
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: isSmall
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 30, color: color),
                const SizedBox(height: 10),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  title,
                  style: TextStyle(fontSize: 12, color: color.withOpacity(0.8)),
                ),
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        color: color.withOpacity(0.8),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 30, color: color),
                ),
              ],
            ),
    );
  }

  // ------- WIDGET: TOMBOL AKSI CEPAT -------
  Widget _buildQuickActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        width: 100, // Ukuran tetap agar rapi
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 28, color: color),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
