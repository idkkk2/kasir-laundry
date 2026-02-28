import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class MasterReportScreen extends StatefulWidget {
  const MasterReportScreen({super.key});

  @override
  State<MasterReportScreen> createState() => _MasterReportScreenState();
}

class _MasterReportScreenState extends State<MasterReportScreen> {
  // Pilihan Periode
  String _selectedPeriod = 'Hari Ini';
  final List<String> _periodOptions = [
    'Hari Ini',
    '7 Hari Terakhir',
    'Bulan Ini',
    'Custom Tanggal',
  ];

  // Rentang Tanggal Default
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();

  // Warna Tema (Biru Profesional)
  final Color _primaryDark = const Color(0xFF1E3A8A);
  final Color _primaryLight = const Color(0xFF3B82F6);

  @override
  void initState() {
    super.initState();
    _updateDateRange('Hari Ini');
  }

  // --- LOGIKA FILTER TANGGAL ---
  void _updateDateRange(String period) async {
    DateTime now = DateTime.now();
    DateTime start, end;

    switch (period) {
      case 'Hari Ini':
        start = now;
        end = now;
        break;
      case '7 Hari Terakhir':
        start = now.subtract(const Duration(days: 6));
        end = now;
        break;
      case 'Bulan Ini':
        start = DateTime(now.year, now.month, 1);
        end = DateTime(now.year, now.month + 1, 0);
        break;
      case 'Custom Tanggal':
        final DateTimeRange? picked = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
          initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme: ColorScheme.light(
                  primary: _primaryDark,
                  onPrimary: Colors.white,
                  onSurface: Colors.black,
                ),
              ),
              child: child!,
            );
          },
        );
        if (picked != null) {
          start = picked.start;
          end = picked.end;
        } else {
          return; // Batal
        }
        break;
      default:
        start = now;
        end = now;
    }

    setState(() {
      _selectedPeriod = period;
      _startDate = start;
      _endDate = end;
    });
  }

  // Helper Format
  String _formatCurrency(num amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  String _formatDateRange() {
    // Jika rentang dalam hari yang sama
    if (_startDate.year == _endDate.year &&
        _startDate.month == _endDate.month &&
        _startDate.day == _endDate.day) {
      return DateFormat('EEEE, dd MMM yyyy', 'id_ID').format(_startDate);
    }
    // Jika rentang beda hari
    String start = DateFormat('dd MMM').format(_startDate);
    String end = DateFormat('dd MMM yyyy').format(_endDate);
    return "$start - $end";
  }

  String _getItemDetails(List items) {
    if (items.isEmpty) return "-";
    var first = items[0];
    String text = "${first['name']} (${first['qty']} ${first['unit']})";
    if (items.length > 1) {
      text += " + ${items.length - 1} item lain";
    }
    return text;
  }

  @override
  Widget build(BuildContext context) {
    // Set Jam Awal (00:00:00) dan Akhir (23:59:59)
    DateTime startFilter = DateTime(
      _startDate.year,
      _startDate.month,
      _startDate.day,
    );
    DateTime endFilter = DateTime(
      _endDate.year,
      _endDate.month,
      _endDate.day,
      23,
      59,
      59,
    );

    return Scaffold(
      backgroundColor: Colors.grey[100],

      // --- HEADER & FILTER ---
      appBar: AppBar(
        title: const Text(
          "Laporan Keuangan",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: _primaryDark,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          // Dropdown Filter di Pojok Kanan
          Theme(
            data: Theme.of(context).copyWith(
              canvasColor: _primaryDark, // Warna background dropdown
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _periodOptions.contains(_selectedPeriod)
                    ? _selectedPeriod
                    : 'Custom Tanggal',
                icon: const Padding(
                  padding: EdgeInsets.only(right: 10),
                  child: Icon(Icons.filter_list, color: Colors.white),
                ),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                onChanged: (String? newValue) {
                  if (newValue != null) _updateDateRange(newValue);
                },
                items: _periodOptions.map<DropdownMenuItem<String>>((
                  String value,
                ) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('transaksi')
            .where(
              'created_at',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startFilter),
            )
            .where(
              'created_at',
              isLessThanOrEqualTo: Timestamp.fromDate(endFilter),
            )
            .orderBy('created_at', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  "Error: ${snapshot.error}\n\nPastikan Index Firestore sudah dibuat.",
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          // --- LOGIKA FILTER (PENTING) ---
          // Pastikan tidak menghitung data yang dihapus (is_deleted: true)
          // Filter dilakukan di client side (di sini)
          final validDocs = docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['is_deleted'] != true;
          }).toList();

          // --- KALKULASI TOTAL ---
          double totalOmset = 0;
          int totalTransaksi = validDocs.length;
          int totalItems = 0;

          for (var doc in validDocs) {
            final data = doc.data() as Map<String, dynamic>;
            totalOmset += (data['total_price'] as num?)?.toDouble() ?? 0;

            List items = data['items'] ?? [];
            for (var item in items) {
              totalItems += (item['qty'] as num).toInt();
            }
          }

          return Column(
            children: [
              // ===========================================
              // 1. CARD STATISTIK (DESAIN PREMIUM)
              // ===========================================
              Stack(
                clipBehavior: Clip.none,
                children: [
                  // Latar Biru
                  Container(
                    height: 100,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [_primaryDark, _primaryLight],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(30),
                      ),
                    ),
                  ),

                  // Keterangan Tanggal (Floating)
                  Positioned(
                    top: 10,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _formatDateRange(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Card Putih Utama
                  Container(
                    margin: const EdgeInsets.fromLTRB(20, 50, 20, 0),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: _primaryDark.withOpacity(0.15),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text(
                          "Total Pendapatan",
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _formatCurrency(totalOmset),
                          style: TextStyle(
                            color: _primaryDark,
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Statistik Kecil
                        Row(
                          children: [
                            Expanded(
                              child: _buildMiniStat(
                                icon: Icons.receipt_long,
                                color: Colors.blue,
                                value: "$totalTransaksi",
                                label: "Nota",
                              ),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: _buildMiniStat(
                                icon: Icons.local_laundry_service,
                                color: Colors.orange,
                                value: "$totalItems",
                                label: "Total Item",
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // ===========================================
              // 2. LIST RIWAYAT TRANSAKSI
              // ===========================================
              Expanded(
                child: validDocs.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 60,
                              color: Colors.grey[300],
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              "Tidak ada data transaksi",
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        itemCount: validDocs.length,
                        separatorBuilder: (c, i) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final data =
                              validDocs[index].data() as Map<String, dynamic>;
                          final Timestamp timestamp = data['created_at'];

                          // Format Jam/Tanggal
                          String timeInfo = DateFormat(
                            'dd/MM HH:mm',
                          ).format(timestamp.toDate());
                          // Detail Barang
                          String itemsDetail = _getItemDetails(
                            data['items'] ?? [],
                          );

                          // Warna status
                          String status = data['status'] ?? 'Proses';
                          Color statusColor = status == 'Selesai'
                              ? Colors.green
                              : (status == 'Batal'
                                    ? Colors.red
                                    : Colors.orange);

                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(15),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                              border: Border(
                                left: BorderSide(color: statusColor, width: 4),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  // Waktu
                                  Column(
                                    children: [
                                      Text(
                                        timeInfo,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey[700],
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Icon(
                                        Icons.circle,
                                        size: 8,
                                        color: statusColor,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 15),

                                  // Detail
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          data['customer_name'] ?? 'Pelanggan',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          itemsDetail,
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 13,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Harga
                                  Text(
                                    _formatCurrency(data['total_price'] ?? 0),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      color: _primaryDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  // Widget Kecil
  Widget _buildMiniStat({
    required IconData icon,
    required Color color,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 11)),
        ],
      ),
    );
  }
}
